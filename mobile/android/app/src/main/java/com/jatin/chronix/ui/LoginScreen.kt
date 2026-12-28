package com.jatin.chronix.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.EventAvailable
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentType
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.jatin.chronix.AppViewModel
import com.jatin.chronix.R
import com.jatin.chronix.domain.looksLikeEmail

@Composable
fun LoginScreen(model: AppViewModel) {
    var signingUp by rememberSaveable { mutableStateOf(false) }
    var name by rememberSaveable { mutableStateOf("") }
    var email by rememberSaveable { mutableStateOf("") }
    // Not saveable: a password has no business in the saved instance state.
    var password by remember { mutableStateOf("") }

    val canSubmit = looksLikeEmail(email) && password.isNotEmpty() &&
        (!signingUp || (name.isNotBlank() && password.length >= 8))
    fun submit() {
        if (canSubmit) model.authenticate(name.takeIf { signingUp }, email, password) { signingUp = false }
    }

    Box(Modifier.fillMaxSize().safeDrawingPadding().imePadding(), contentAlignment = Alignment.TopCenter) {
        Column(
            Modifier.verticalScroll(rememberScrollState()).widthIn(max = 460.dp).padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Box(
                Modifier.padding(top = 40.dp).size(76.dp)
                    .background(MaterialTheme.colorScheme.primary, RoundedCornerShape(21.dp)),
                contentAlignment = Alignment.Center,
            ) {
                Icon(Icons.Default.EventAvailable, null, Modifier.size(36.dp), tint = MaterialTheme.colorScheme.onPrimary)
            }
            Text(
                stringResource(if (signingUp) R.string.create_your_account else R.string.welcome_back),
                style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center,
            )
            Text(
                stringResource(if (signingUp) R.string.start_planning else R.string.log_in_hint),
                color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center,
            )
            if (signingUp) {
                OutlinedTextField(
                    name, { name = it },
                    Modifier.fillMaxWidth().semantics { contentType = ContentType.PersonFullName },
                    label = { Text(stringResource(R.string.name)) }, singleLine = true, shape = CardShape,
                    keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Words, imeAction = ImeAction.Next),
                )
            }
            OutlinedTextField(
                email, { email = it },
                Modifier.fillMaxWidth().semantics { contentType = ContentType.EmailAddress },
                label = { Text(stringResource(R.string.email)) }, singleLine = true, shape = CardShape,
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email, imeAction = ImeAction.Next),
            )
            OutlinedTextField(
                password, { password = it },
                Modifier.fillMaxWidth().semantics { contentType = if (signingUp) ContentType.NewPassword else ContentType.Password },
                label = { Text(stringResource(if (signingUp) R.string.password_8 else R.string.password)) },
                singleLine = true, shape = CardShape,
                visualTransformation = PasswordVisualTransformation(),
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password, imeAction = ImeAction.Go),
                keyboardActions = KeyboardActions(onGo = { submit() }),
            )
            ErrorNote(model.authError)
            BusyButton(
                stringResource(if (signingUp) R.string.create_account else R.string.log_in),
                busy = model.authBusy, enabled = canSubmit, onClick = ::submit,
            )
            TextButton({
                model.authError = null
                signingUp = !signingUp
            }) { Text(stringResource(if (signingUp) R.string.have_account else R.string.new_here)) }
        }
    }
}
