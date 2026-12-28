package com.jatin.chronix

import android.app.Application
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.jatin.chronix.data.ApiException
import com.jatin.chronix.data.ApiProtocol
import com.jatin.chronix.data.Cache
import com.jatin.chronix.data.ChronixApi
import com.jatin.chronix.data.Event
import com.jatin.chronix.data.GraphQlApi
import com.jatin.chronix.data.Guest
import com.jatin.chronix.data.HttpTransport
import com.jatin.chronix.data.LoginBody
import com.jatin.chronix.data.NameBody
import com.jatin.chronix.data.Place
import com.jatin.chronix.data.PlaceSuggestion
import com.jatin.chronix.data.Prefs
import com.jatin.chronix.data.RestApi
import com.jatin.chronix.data.Settings
import com.jatin.chronix.data.SignupBody
import com.jatin.chronix.data.TokenStore
import com.jatin.chronix.data.User
import com.jatin.chronix.domain.EventDraft
import com.jatin.chronix.domain.GuestDraft
import com.jatin.chronix.domain.start
import com.jatin.chronix.reminders.Reminders
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

enum class Tab { EVENTS, GUESTS, SETTINGS }

/** Screens opened on top of the tabs. */
sealed interface Screen {
    data class EventDetail(val id: String) : Screen
    data class GuestDetail(val id: String) : Screen
    data object Profile : Screen
    data object TimeZones : Screen
    class EventEditor(val id: String?, original: EventDraft) : Screen {
        var original by mutableStateOf(original)
            private set
        var draft by mutableStateOf(original)
        var saving by mutableStateOf(false)
        var error by mutableStateOf<UiError?>(null)
        val hasChanges get() = draft != original

        /** Drops guests deleted elsewhere, which would make every save fail. */
        fun keepGuests(existing: Set<String>) {
            draft = draft.copy(guestIds = draft.guestIds.intersect(existing))
            original = original.copy(guestIds = original.guestIds.intersect(existing))
        }
    }
    class GuestEditor(val id: String?, original: GuestDraft) : Screen {
        val original = original
        var draft by mutableStateOf(original)
        var saving by mutableStateOf(false)
        var error by mutableStateOf<UiError?>(null)
        val hasChanges get() = draft != original
    }
}

/** A message for the person: the server's own words if it gave any, otherwise one of ours. */
data class UiError(val reason: String?, val fallback: Int)

private fun Throwable.toUiError(fallback: Int) = UiError((this as? ApiException)?.reason, fallback)

class AppViewModel(application: Application) : AndroidViewModel(application) {
    private val prefs = Prefs(application)
    private val tokens = TokenStore(application)
    private val cache = Cache(application)
    @Volatile private var token: String? = tokens.read()
    private val http = HttpTransport(BuildConfig.API_BASE_URL, { token }) { rejected ->
        viewModelScope.launch { if (token == rejected) logout() }
    }
    private val rest = RestApi(http)
    // A REST-only server would otherwise lock the user out: the switch is behind sign-in.
    private val graphQl = GraphQlApi(http) {
        viewModelScope.launch { update { it.copy(apiProtocol = ApiProtocol.REST) } }
    }

    /** The client chosen in Settings. It is read on every call, so a change applies at once. */
    private val api: ChronixApi get() = if (settings.apiProtocol == ApiProtocol.GRAPHQL) graphQl else rest

    /** Work tied to the signed-in account. Logging out cancels it, so nothing is written back afterwards. */
    private var session = newSession()
    private fun newSession() = CoroutineScope(viewModelScope.coroutineContext + SupervisorJob(viewModelScope.coroutineContext[Job]))

    var signedIn by mutableStateOf(token != null)
        private set
    var settings by mutableStateOf(prefs.load())
        private set
    var events by mutableStateOf(if (token != null) cache.events() else emptyList())
        private set
    var guests by mutableStateOf(if (token != null) cache.guests() else emptyList())
        private set
    var user by mutableStateOf<User?>(null)
        private set

    var tab by mutableStateOf(Tab.EVENTS)
    val stack = mutableStateListOf<Screen>()

    var loadingEvents by mutableStateOf(false)
        private set
    var eventsError by mutableStateOf<UiError?>(null)
        private set
    var loadingGuests by mutableStateOf(false)
        private set
    var guestsError by mutableStateOf<UiError?>(null)
        private set
    var syncing by mutableStateOf(false)
        private set
    var syncError by mutableStateOf<UiError?>(null)
        private set
    var deleting by mutableStateOf(false)
        private set
    var actionError by mutableStateOf<UiError?>(null)

    var authBusy by mutableStateOf(false)
        private set
    var authError by mutableStateOf<UiError?>(null)

    val places = mutableStateMapOf<String, Place>()
    val failedPlaces = mutableStateMapOf<String, Boolean>()

    fun open(screen: Screen) {
        actionError = null
        stack.add(screen)
    }

    fun back() {
        stack.removeLastOrNull()
    }

    init {
        // With no readable token there is no session, so nothing of the last one should remain.
        if (token == null) {
            cache.clear()
            Reminders.cancelAll(application)
        }
    }

    // Account

    /** Returns through [onSignedUp] so the form can switch to logging in if only the login then fails. */
    fun authenticate(name: String?, email: String, password: String, onSignedUp: () -> Unit) {
        if (authBusy) return
        authBusy = true
        authError = null
        viewModelScope.launch {
            try {
                if (name != null) {
                    api.signup(SignupBody(name.trim(), email.trim(), password))
                    // The account exists now, so a failed login below must not try to create it again.
                    onSignedUp()
                }
                val reply = api.login(LoginBody(email.trim(), password))
                tokens.save(reply.token)
                token = reply.token
                tab = Tab.EVENTS
                signedIn = true
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                authError = e.toUiError(R.string.error_unknown)
            }
            authBusy = false
        }
    }

    fun logout() {
        session.cancel()
        session = newSession()
        token = null
        tokens.clear()
        cache.clear()
        Reminders.cancelAll(getApplication())
        stack.clear()
        events = emptyList()
        guests = emptyList()
        user = null
        places.clear()
        failedPlaces.clear()
        loadingEvents = false
        loadingGuests = false
        syncing = false
        deleting = false
        eventsError = null
        guestsError = null
        syncError = null
        actionError = null
        authError = null
        update { it.copy(lastSynced = 0) }
        signedIn = false
    }

    fun loadProfile() {
        session.launch { attempt({ actionError = it }, R.string.error_load_profile) { user = api.profile() } }
    }

    fun saveName(name: String, onSaved: () -> Unit) {
        session.launch {
            actionError = null
            attempt({ actionError = it }, R.string.error_update_profile) {
                user = api.updateProfile(NameBody(name.trim()))
                onSaved()
            }
        }
    }

    // Settings

    fun update(change: (Settings) -> Settings) {
        val next = change(settings)
        if (next == settings) return
        settings = next
        prefs.save(next)
        reschedule()
    }

    var graphQlUnavailable by mutableStateOf(false)
        private set
    private var protocolCheck: Job? = null

    /** Switches to GraphQL only after the server has answered over it. */
    fun chooseProtocol(choice: ApiProtocol) {
        protocolCheck?.cancel()
        graphQlUnavailable = false
        if (choice == ApiProtocol.REST) {
            update { it.copy(apiProtocol = choice) }
            return
        }
        protocolCheck = viewModelScope.launch {
            if (graphQl.isAvailable()) update { it.copy(apiProtocol = choice) } else graphQlUnavailable = true
        }
    }

    fun reschedule() {
        if (signedIn) Reminders.reschedule(getApplication(), events)
    }

    // Data

    fun refreshEvents() {
        if (loadingEvents) return
        loadingEvents = true
        session.launch {
            eventsError = null
            attempt({ eventsError = it }, R.string.error_events_offline) { putEvents(api.events()) }
            loadingEvents = false
        }
    }

    fun refreshGuests() {
        if (loadingGuests) return
        loadingGuests = true
        session.launch {
            guestsError = null
            attempt({ guestsError = it }, R.string.error_guests_offline) {
                putGuests(api.guests())
                val existing = guests.map { it.id }.toSet()
                stack.filterIsInstance<Screen.EventEditor>().forEach { it.keepGuests(existing) }
            }
            loadingGuests = false
        }
    }

    fun sync() {
        if (syncing) return
        syncing = true
        session.launch {
            syncError = null
            attempt({ syncError = it }, R.string.error_server) {
                putGuests(api.guests())
                putEvents(api.events())
                update { it.copy(lastSynced = System.currentTimeMillis()) }
            }
            syncing = false
        }
    }

    fun save(editor: Screen.EventEditor, onSaved: () -> Unit) {
        if (editor.saving || !editor.draft.isValid) return
        editor.saving = true
        editor.error = null
        session.launch {
            attempt({ editor.error = it }, R.string.error_save_event) {
                val body = editor.draft.toBody()
                val saved = editor.id?.let { api.updateEvent(it, body) } ?: api.createEvent(body)
                putEvents(events.filter { it.id != saved.id } + saved)
                onSaved()
                stack.remove(editor)
            }
            editor.saving = false
        }
    }

    fun save(editor: Screen.GuestEditor, onSaved: () -> Unit) {
        if (editor.saving || !editor.draft.isValid) return
        editor.saving = true
        editor.error = null
        session.launch {
            attempt({ editor.error = it }, R.string.error_save_guest) {
                val body = editor.draft.toBody()
                val saved = editor.id?.let { api.updateGuest(it, body) } ?: api.createGuest(body)
                putGuests(guests.filter { it.id != saved.id } + saved)
                // Events carry their own copy of each guest.
                putEvents(events.map { event -> event.copy(guests = event.guests.map { if (it.id == saved.id) saved else it }) })
                onSaved()
                stack.remove(editor)
            }
            editor.saving = false
        }
    }

    fun deleteEvent(id: String) = delete(Screen.EventDetail(id), R.string.error_delete_event) {
        api.deleteEvent(id)
        putEvents(events.filter { it.id != id })
    }

    fun deleteGuest(id: String) = delete(Screen.GuestDetail(id), R.string.error_delete_guest) {
        api.deleteGuest(id)
        putGuests(guests.filter { it.id != id })
        putEvents(events.map { event -> event.copy(guests = event.guests.filter { it.id != id }) })
    }

    private fun delete(screen: Screen, fallback: Int, action: suspend () -> Unit) {
        if (deleting) return
        deleting = true
        actionError = null
        session.launch {
            attempt({ actionError = it }, fallback) {
                action()
                stack.remove(screen)
            }
            deleting = false
        }
    }

    fun loadPlace(id: String) {
        if (places.containsKey(id)) return
        failedPlaces.remove(id)
        session.launch {
            attempt({ failedPlaces[id] = true }, R.string.error_place) { places[id] = api.place(id) }
        }
    }

    suspend fun searchPlaces(query: String): Result<List<PlaceSuggestion>> = try {
        Result.success(api.searchPlaces(query))
    } catch (e: CancellationException) {
        throw e
    } catch (e: Exception) {
        Result.failure(e)
    }

    private fun putEvents(list: List<Event>) {
        events = list.sortedBy { it.start }
        cache.saveEvents(events)
        reschedule()
    }

    private fun putGuests(list: List<Guest>) {
        guests = list.sortedBy { it.name.lowercase() }
        cache.saveGuests(guests)
    }

    private suspend fun attempt(onError: (UiError) -> Unit, fallback: Int, action: suspend () -> Unit) {
        try {
            action()
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            onError(e.toUiError(fallback))
        }
    }
}
