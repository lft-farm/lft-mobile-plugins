package com.lftfarm.fieldnotes

import android.graphics.BitmapFactory
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.animation.AnimatedVisibilityScope
import androidx.compose.animation.SharedTransitionLayout
import androidx.compose.animation.SharedTransitionScope
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.testTagsAsResourceId
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController

private val Paper = Color(0xFFF8F5EC)
private val Ink = Color(0xFF243730)
private val CardShape = RoundedCornerShape(20.dp)
private const val Journal = "journal"

private enum class Entry(val id: String, val date: String, val title: String, val note: String) {
    Lake("lake", "08 JUN 2026", "A quiet lake",
        "We paused at the water and watched the light change."),
    Hills("hills", "22 MAY 2026", "Out past the hills",
        "A short walk became an afternoon outside."),
    Forest("forest", "18 APR 2026", "At the edge of the woods",
        "We stood still for a moment before carrying on."),
    Peaks("peaks", "10 APR 2026", "The high path",
        "Clouds passed over the ridge while we took a break."),
    Morning("morning", "03 APR 2026", "Before the town woke",
        "The fields were still quiet at first light.");

    val route: String get() = "detail-$id"
}

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            MaterialTheme(colorScheme = lightColorScheme(primary = Ink, background = Paper)) {
                FieldNotes()
            }
        }
    }
}

@Composable
private fun FieldNotes() {
    val nav = rememberNavController()
    SharedTransitionLayout {
        NavHost(
            navController = nav,
            startDestination = Journal,
            modifier = Modifier.semantics { testTagsAsResourceId = true },
        ) {
            composable(Journal) {
                JournalList(this) { entry ->
                    if (nav.currentDestination?.route == Journal) {
                        nav.navigate(entry.route)
                    }
                }
            }
            Entry.entries.forEach { entry ->
                composable(entry.route) {
                    Detail(entry, this) { nav.popBackStack() }
                }
            }
        }
    }
}

@Composable
private fun SharedTransitionScope.JournalList(
    visibility: AnimatedVisibilityScope,
    open: (Entry) -> Unit,
) {
    Scaffold(containerColor = Paper, contentWindowInsets = WindowInsets.safeDrawing) { padding ->
        Box(
            modifier = Modifier.fillMaxSize().padding(padding),
            contentAlignment = Alignment.TopCenter,
        ) {
            LazyColumn(
                modifier = Modifier.widthIn(max = 620.dp).testTag("journal-list"),
                verticalArrangement = Arrangement.spacedBy(18.dp),
                contentPadding = PaddingValues(24.dp),
            ) {
                item { Text("Field Notes", color = Ink, fontSize = 42.sp, fontFamily = FontFamily.Serif) }
                items(Entry.entries, key = { it.id }) { entry ->
                    Card(
                        onClick = { open(entry) },
                        modifier = Modifier.fillMaxWidth().testTag("open-${entry.id}"),
                        colors = CardDefaults.cardColors(containerColor = Color.White),
                        shape = CardShape,
                    ) {
                        EntryPhoto(entry, 2.9f, visibility)
                        EntryLabel(entry, detail = false, modifier = Modifier.padding(12.dp))
                    }
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun SharedTransitionScope.Detail(
    entry: Entry,
    visibility: AnimatedVisibilityScope,
    navigateUp: () -> Unit,
) {
    Scaffold(
        modifier = Modifier.testTag(entry.route),
        containerColor = Paper,
        contentWindowInsets = WindowInsets.safeDrawing,
        topBar = {
            TopAppBar(
                title = {},
                colors = TopAppBarDefaults.topAppBarColors(containerColor = Paper),
                navigationIcon = {
                    IconButton(
                        onClick = navigateUp,
                        modifier = Modifier.semantics { contentDescription = "Back" },
                    ) {
                        Text("‹", fontSize = 32.sp, color = Ink)
                    }
                },
            )
        },
    ) { padding ->
        Box(
            modifier = Modifier.fillMaxSize().padding(padding),
            contentAlignment = Alignment.TopCenter,
        ) {
            LazyColumn(
                modifier = Modifier.widthIn(max = 620.dp),
                verticalArrangement = Arrangement.spacedBy(18.dp),
                contentPadding = PaddingValues(24.dp),
            ) {
                item { EntryPhoto(entry, 1.12f, visibility) }
                item { EntryLabel(entry, detail = true) }
                item { Text(entry.note, color = Ink, fontSize = 17.sp) }
            }
        }
    }
}

@Composable
private fun SharedTransitionScope.EntryPhoto(
    entry: Entry,
    ratio: Float,
    visibility: AnimatedVisibilityScope,
) {
    val context = LocalContext.current
    val image = remember(entry, context) {
        context.assets.open("${entry.id}.jpg").use { stream ->
            BitmapFactory.decodeStream(stream).asImageBitmap()
        }
    }
    Image(
        bitmap = image,
        contentDescription = null,
        contentScale = ContentScale.Crop,
        modifier = Modifier
            .sharedElement(rememberSharedContentState(entry.id), visibility)
            .fillMaxWidth()
            .aspectRatio(ratio)
            .clip(CardShape)
            .background(Paper),
    )
}

@Composable
private fun EntryLabel(entry: Entry, detail: Boolean, modifier: Modifier = Modifier) {
    Column(modifier, verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Text(entry.date, color = Ink, fontSize = 11.sp, letterSpacing = 1.3.sp)
        Text(
            entry.title,
            color = Ink,
            fontSize = if (detail) 38.sp else 24.sp,
            fontFamily = FontFamily.Serif,
        )
    }
}
