package com.example.mobilelogging.android

import android.os.Bundle
import android.util.Log
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp

private const val LOG_TAG = "MobileLoggingPoC"
private const val TEST_MESSAGE = "Mobile Logging PoC - Test Error"
private const val EMPTY_MESSAGE = "No error generated yet."

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            MaterialTheme {
                Scaffold { insets ->
                    LoggingScreen(Modifier.padding(insets))
                }
            }
        }
    }
}

@Composable
private fun LoggingScreen(modifier: Modifier = Modifier) {
    var errorCount by rememberSaveable { mutableIntStateOf(0) }
    var lastMessage by rememberSaveable { mutableStateOf(EMPTY_MESSAGE) }

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(24.dp),
        verticalArrangement = Arrangement.spacedBy(20.dp)
    ) {
        Text("Mobile Logging PoC", style = MaterialTheme.typography.headlineMedium)
        Text("Native Android · Jetpack Compose", color = MaterialTheme.colorScheme.onSurfaceVariant)

        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Text("Local baseline", style = MaterialTheme.typography.titleMedium)
                Text("Errors generated")
                Text(errorCount.toString(), style = MaterialTheme.typography.displaySmall)
                HorizontalDivider()
                Text("Last event")
                Text(lastMessage)
            }
        }

        Button(
            onClick = {
                try {
                    throw IllegalStateException(TEST_MESSAGE)
                } catch (error: IllegalStateException) {
                    // Baseline hook: replace/augment with the EDOT Logs API in the next phase.
                    Log.e(LOG_TAG, TEST_MESSAGE, error)
                    errorCount += 1
                    lastMessage = TEST_MESSAGE
                }
            },
            modifier = Modifier.fillMaxWidth()
        ) {
            Text("Generate test error")
        }

        OutlinedButton(
            onClick = {
                errorCount = 0
                lastMessage = EMPTY_MESSAGE
            },
            modifier = Modifier.fillMaxWidth()
        ) {
            Text("Reset")
        }

        Text(
            "Synthetic data only. Local console output; no SDK or network connection.",
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant
        )
    }
}
