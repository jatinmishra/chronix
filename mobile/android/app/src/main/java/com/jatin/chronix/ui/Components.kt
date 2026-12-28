package com.jatin.chronix.ui

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.HapticFeedbackConstants
import android.widget.Toast
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.jatin.chronix.R
import com.jatin.chronix.UiError
import com.jatin.chronix.domain.EventStatus
import com.jatin.chronix.domain.initials
import java.time.Instant

val CardShape = RoundedCornerShape(12.dp)

/** The raised surface used for rows and panels. */
@Composable
fun Panel(
    modifier: Modifier = Modifier,
    onClick: (() -> Unit)? = null,
    padding: Dp = 16.dp,
    content: @Composable ColumnScope.() -> Unit,
) {
    val body = @Composable { Column(Modifier.padding(padding), content = content) }
    val color = MaterialTheme.colorScheme.surfaceContainer
    if (onClick == null) Surface(modifier.fillMaxWidth(), CardShape, color, content = body)
    else Surface(onClick, modifier.fillMaxWidth(), shape = CardShape, color = color, content = body)
}

@Composable
fun SectionLabel(text: String, modifier: Modifier = Modifier) {
    Text(
        text, modifier,
        style = MaterialTheme.typography.titleSmall,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
    )
}

@Composable
fun SectionHeader(title: String, icon: ImageVector, detail: String? = null) {
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        IconBadge(icon)
        Text(title, Modifier.weight(1f), style = MaterialTheme.typography.titleMedium)
        if (detail != null) Text(detail, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

@Composable
fun IconBadge(icon: ImageVector) {
    Box(
        Modifier.size(28.dp).background(MaterialTheme.colorScheme.primary, RoundedCornerShape(8.dp)),
        contentAlignment = Alignment.Center,
    ) {
        Icon(icon, null, Modifier.size(16.dp), tint = MaterialTheme.colorScheme.onPrimary)
    }
}

@Composable
fun Avatar(name: String, size: Dp = 40.dp, modifier: Modifier = Modifier) {
    Box(
        modifier.size(size).clip(CircleShape).background(MaterialTheme.colorScheme.surfaceContainerHighest)
            .clearAndSetSemantics {},
        contentAlignment = Alignment.Center,
    ) {
        Text(
            initials(name),
            fontSize = with(LocalDensity.current) { (size * 0.36f).toSp() },
            fontWeight = FontWeight.SemiBold,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}

@Composable
fun AvatarStack(names: List<String>, max: Int = 3) {
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy((-6).dp)) {
        names.take(max).forEach { Avatar(it, 26.dp) }
        if (names.size > max) {
            Text("+${names.size - max}", Modifier.padding(start = 10.dp), style = MaterialTheme.typography.labelSmall)
        }
    }
}

@Composable
fun DateTile(date: Instant, muted: Boolean = false) {
    val formats = LocalFormats.current
    val color = if (muted) MaterialTheme.colorScheme.onSurfaceVariant else MaterialTheme.colorScheme.primary
    Column(
        Modifier.size(54.dp).background(color.copy(alpha = 0.12f), CardShape),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        Text(formats.monthShort(date).uppercase(formats.locale), style = MaterialTheme.typography.labelSmall, color = color, maxLines = 1)
        Text(formats.dayNumber(date), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold, color = color)
    }
}

@Composable
fun StatusBadge(status: EventStatus) {
    val (text, color) = when (status) {
        EventStatus.LIVE -> R.string.live_now to LiveGreen
        EventStatus.UPCOMING -> R.string.upcoming to MaterialTheme.colorScheme.primary
        EventStatus.PAST -> R.string.ended to MaterialTheme.colorScheme.onSurfaceVariant
    }
    Text(
        stringResource(text),
        Modifier.background(color.copy(alpha = 0.14f), CircleShape).padding(horizontal = 9.dp, vertical = 4.dp),
        style = MaterialTheme.typography.labelSmall,
        color = color,
    )
}

@Composable
fun EmptyState(icon: ImageVector, title: String, hint: String? = null, action: String? = null, onAction: () -> Unit = {}) {
    Column(
        Modifier.fillMaxWidth().padding(32.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Icon(icon, null, Modifier.size(40.dp), tint = MaterialTheme.colorScheme.onSurfaceVariant)
        Text(title, style = MaterialTheme.typography.titleMedium, textAlign = TextAlign.Center)
        if (hint != null) Text(hint, color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = TextAlign.Center)
        if (action != null) Button(onAction) { Text(action) }
    }
}

@Composable
fun UiError.text(): String = reason ?: stringResource(fallback)

@Composable
fun ErrorNote(error: UiError?, modifier: Modifier = Modifier) {
    if (error == null) return
    Text(error.text(), modifier, color = MaterialTheme.colorScheme.error, style = MaterialTheme.typography.bodyMedium)
}

@Composable
fun ConfirmDialog(
    title: String,
    text: String?,
    confirm: String,
    dismiss: String,
    onConfirm: () -> Unit,
    onDismiss: () -> Unit,
) {
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(title) },
        text = text?.let { { Text(it) } },
        confirmButton = { TextButton({ onDismiss(); onConfirm() }) { Text(confirm, color = MaterialTheme.colorScheme.error) } },
        dismissButton = { TextButton(onDismiss) { Text(dismiss) } },
    )
}

@Composable
fun BusyButton(text: String, busy: Boolean, enabled: Boolean, onClick: () -> Unit, modifier: Modifier = Modifier) {
    Button(onClick, modifier.fillMaxWidth(), enabled = enabled && !busy, shape = CardShape) {
        if (busy) CircularProgressIndicator(Modifier.size(20.dp), strokeWidth = 2.dp)
        else Text(text, Modifier.padding(vertical = 4.dp), fontWeight = FontWeight.SemiBold)
    }
}

@Composable
fun BackButton(onClick: () -> Unit) {
    IconButton(onClick) { Icon(Icons.AutoMirrored.Filled.ArrowBack, stringResource(R.string.back)) }
}

@Composable
fun SearchField(value: String, onValueChange: (String) -> Unit, placeholder: String, modifier: Modifier = Modifier) {
    OutlinedTextField(
        value, onValueChange, modifier.fillMaxWidth(),
        placeholder = { Text(placeholder) },
        leadingIcon = { Icon(Icons.Default.Search, null) },
        singleLine = true,
        shape = CardShape,
    )
}

/** A short tick of feedback that respects the setting. */
@Composable
fun rememberHaptic(): () -> Unit {
    val view = LocalView.current
    val enabled = LocalSettings.current.haptics
    return { if (enabled) view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK) }
}

/** Hands off to another app: dialer, mail, maps or settings. */
fun Context.launchSafely(intent: Intent) {
    try {
        startActivity(intent)
    } catch (e: ActivityNotFoundException) {
        Toast.makeText(this, R.string.no_app, Toast.LENGTH_SHORT).show()
    }
}

fun viewIntent(uri: String) = Intent(Intent.ACTION_VIEW, Uri.parse(uri))

