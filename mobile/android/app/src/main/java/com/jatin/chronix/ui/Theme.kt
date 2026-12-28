package com.jatin.chronix.ui

import android.app.Activity
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalView
import androidx.core.view.WindowCompat
import com.jatin.chronix.data.Appearance

// Flat colors shared with the web and iOS apps. No gradients and no dynamic color.
private val Light = lightColorScheme(
    primary = Color(0xFF4B45E5), onPrimary = Color.White,
    primaryContainer = Color(0xFFEDECFF), onPrimaryContainer = Color(0xFF2E2AA8),
    secondaryContainer = Color(0xFFEDECFF), onSecondaryContainer = Color(0xFF2E2AA8),
    background = Color(0xFFF4F4F8), onBackground = Color(0xFF1A1930),
    surface = Color(0xFFF4F4F8), onSurface = Color(0xFF1A1930),
    surfaceVariant = Color(0xFFEDEDF2), onSurfaceVariant = Color(0xFF66657A),
    surfaceContainerLowest = Color.White, surfaceContainerLow = Color.White, surfaceContainer = Color.White,
    surfaceContainerHigh = Color.White, surfaceContainerHighest = Color(0xFFEDEDF2),
    outline = Color(0xFF8C8BA0), outlineVariant = Color(0xFFE2E2EA),
    error = Color(0xFFD22222),
)

private val Dark = darkColorScheme(
    primary = Color(0xFF8F8BFF), onPrimary = Color(0xFF14123D),
    primaryContainer = Color(0xFF2A285C), onPrimaryContainer = Color(0xFFDCDBFF),
    secondaryContainer = Color(0xFF2A285C), onSecondaryContainer = Color(0xFFDCDBFF),
    background = Color(0xFF111118), onBackground = Color(0xFFEDEDF4),
    surface = Color(0xFF111118), onSurface = Color(0xFFEDEDF4),
    surfaceVariant = Color(0xFF282833), onSurfaceVariant = Color(0xFFA5A4B8),
    surfaceContainerLowest = Color(0xFF1B1B24), surfaceContainerLow = Color(0xFF1B1B24),
    surfaceContainer = Color(0xFF1B1B24), surfaceContainerHigh = Color(0xFF22222C),
    surfaceContainerHighest = Color(0xFF2C2C38),
    outline = Color(0xFF77768A), outlineVariant = Color(0xFF30303C),
    error = Color(0xFFFF7B72),
)

val LiveGreen = Color(0xFF1E8E3E)

@Composable
fun ChronixTheme(appearance: Appearance, content: @Composable () -> Unit) {
    val dark = when (appearance) {
        Appearance.SYSTEM -> isSystemInDarkTheme()
        Appearance.LIGHT -> false
        Appearance.DARK -> true
    }
    val view = LocalView.current
    SideEffect {
        val window = (view.context as? Activity)?.window ?: return@SideEffect
        WindowCompat.getInsetsController(window, view).apply {
            isAppearanceLightStatusBars = !dark
            isAppearanceLightNavigationBars = !dark
        }
    }
    MaterialTheme(colorScheme = if (dark) Dark else Light, content = content)
}
