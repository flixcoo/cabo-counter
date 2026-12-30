package de.felixkirchner.cabo_counter

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // Prevents importing the same file again after a restore
        val launchedFromHistory =
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (intent.action == Intent.ACTION_VIEW &&
            (savedInstanceState != null || launchedFromHistory)
        ) {
            intent = Intent(Intent.ACTION_MAIN).setClass(this, javaClass)
        }
        super.onCreate(savedInstanceState)
    }
}
