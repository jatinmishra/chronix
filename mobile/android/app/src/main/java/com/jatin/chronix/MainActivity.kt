package com.jatin.chronix

import android.content.Context
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.viewModels
import com.jatin.chronix.data.inChosenLanguage
import com.jatin.chronix.ui.ChronixApp

class MainActivity : ComponentActivity() {
    private val model: AppViewModel by viewModels()

    override fun attachBaseContext(base: Context) {
        super.attachBaseContext(base.inChosenLanguage())
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent { ChronixApp(model) }
    }

    override fun onResume() {
        super.onResume()
        model.reschedule()
        // A save replaces the whole event, so pick up changes made on other devices.
        if (model.signedIn) model.refreshEvents()
    }
}
