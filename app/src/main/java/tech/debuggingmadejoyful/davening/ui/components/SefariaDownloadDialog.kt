package tech.debuggingmadejoyful.davening.ui.components

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import tech.debuggingmadejoyful.davening.data.sefaria.SefariaDownloadProgress

/**
 * Modal, non-dismissible progress dialog shown while Sefaria texts download. Downloads
 * are quick (a tefilla is well under a megabyte) and the app state is inconsistent
 * until they finish, so blocking is deliberate.
 */
@Composable
fun SefariaDownloadDialog(progress: SefariaDownloadProgress) {
    AlertDialog(
        onDismissRequest = { },
        title = { Text("Downloading from Sefaria") },
        text = {
            Column {
                val tefillaLabel =
                    if (progress.tefillaCount > 1)
                        "${progress.tefillaName} (${progress.tefillaIndex} of ${progress.tefillaCount} tefillot)"
                    else progress.tefillaName
                Text(tefillaLabel, style = MaterialTheme.typography.bodyLarge)
                LinearProgressIndicator(
                    progress = {
                        if (progress.sectionsTotal == 0) 0f
                        else progress.sectionsDone.toFloat() / progress.sectionsTotal
                    },
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(vertical = 12.dp)
                )
                Text(
                    "${progress.sectionsDone} of ${progress.sectionsTotal} sections",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        },
        confirmButton = { }
    )
}
