package com.campura.one.campura_one_student.wear

import android.os.Bundle
import android.content.Context
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.focusable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.DateRange
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.wear.compose.material3.AppScaffold
import androidx.wear.compose.material3.Button
import androidx.wear.compose.material3.ColorScheme
import androidx.wear.compose.material3.DatePicker
import androidx.wear.compose.material3.Icon
import androidx.wear.compose.material3.MaterialTheme
import androidx.wear.compose.material3.ScreenScaffold
import androidx.wear.compose.material3.Text
import androidx.wear.compose.material3.dynamicColorScheme
import androidx.wear.compose.foundation.rotary.RotaryScrollableDefaults
import androidx.wear.compose.foundation.rotary.rotaryScrollable
import androidx.wear.compose.navigation.SwipeDismissableNavHost
import androidx.wear.compose.navigation.composable
import androidx.wear.compose.navigation.rememberSwipeDismissableNavController
import kotlinx.coroutines.launch
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle
import java.time.format.TextStyle
import java.util.Locale

class WatchActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        ViewState.restore(applicationContext)
        val configuration = WatchConfiguration.fromBuildConfig()
        val store = configuration?.let { CalendarStore(applicationContext, it) }
        setContent {
            MaterialTheme(colorScheme = dynamicColorScheme(LocalContext.current) ?: ColorScheme()) {
                if (store == null) {
                    WatchConfigurationError()
                } else {
                    val scope = rememberCoroutineScope()
                    val lifecycle = LocalLifecycleOwner.current
                    LaunchedEffect(store) { store.start() }
                    DisposableEffect(lifecycle, store) {
                        val observer = LifecycleEventObserver { _, event ->
                            if (event == Lifecycle.Event.ON_RESUME) scope.launch { store.refreshIfNeeded() }
                        }
                        lifecycle.lifecycle.addObserver(observer)
                        onDispose { lifecycle.lifecycle.removeObserver(observer) }
                    }
                    WatchRoot(store)
                }
            }
        }
    }
}

@Composable
private fun WatchConfigurationError() = SimpleList {
    item {
        Text(stringResource(R.string.school_setup_required), style = MaterialTheme.typography.titleMedium,
            modifier = Modifier.fillMaxWidth(), textAlign = TextAlign.Center)
    }
    item {
        Text(stringResource(R.string.school_setup_help),
            modifier = Modifier.fillMaxWidth(), textAlign = TextAlign.Center)
    }
}

@Composable
private fun WatchRoot(store: CalendarStore) {
    val nav = rememberSwipeDismissableNavController()
    AppScaffold {
        SwipeDismissableNavHost(navController = nav, startDestination = "home") {
            composable("home") { HomeScreen(store) { nav.navigate(it.name) } }
            for (kind in CalendarKind.entries) {
                composable(kind.name) {
                    CalendarScreen(kind, store,
                        onOptions = { nav.navigate("${kind.name}/options") },
                        onPicker = { nav.navigate("${kind.name}/picker") },
                        onDetail = { id -> nav.navigate("${kind.name}/event/${java.net.URLEncoder.encode(id, "UTF-8")}") },
                    )
                }
                composable("${kind.name}/options") { OptionsScreen(kind, store, { nav.popBackStack() }, { nav.navigate("${kind.name}/picker") }) }
                composable("${kind.name}/picker") { DatePickerScreen(kind) { nav.popBackStack() } }
                composable("${kind.name}/event/{id}") { entry ->
                    val id = java.net.URLDecoder.decode(entry.arguments?.getString("id") ?: "", "UTF-8")
                    val event = IcsCalendar.agenda(store.state(kind).entries, ViewState.selected[kind] ?: LocalDate.now()).find { it.id == id }
                    if (event == null) SimpleList { item { Text(stringResource(R.string.event_updated)) } }
                    else EventDetail(event)
                }
            }
        }
    }
}

private object ViewState {
    var selected by mutableStateOf(mapOf(CalendarKind.COURSES to LocalDate.now(), CalendarKind.SCHOOL to LocalDate.now()))
    var mode by mutableStateOf(mapOf(CalendarKind.COURSES to CalendarMode.DAY, CalendarKind.SCHOOL to CalendarMode.LIST))
    fun restore(context: Context) {
        val preferences = context.getSharedPreferences("watch_views", Context.MODE_PRIVATE)
        mode = CalendarKind.entries.associateWith { kind ->
            CalendarMode.entries.find { it.name == preferences.getString(kind.name, null) }
                ?: if (kind == CalendarKind.COURSES) CalendarMode.DAY else CalendarMode.LIST
        }
    }
    fun changeMode(context: Context, kind: CalendarKind, choice: CalendarMode) {
        mode = mode.toMutableMap().apply { put(kind, choice) }
        context.getSharedPreferences("watch_views", Context.MODE_PRIVATE).edit().putString(kind.name, choice.name).apply()
    }
}

@Composable
private fun HomeScreen(store: CalendarStore, open: (CalendarKind) -> Unit) = SimpleList {
    item { Text(stringResource(R.string.app_name), style = MaterialTheme.typography.titleLarge, modifier = Modifier.fillMaxWidth(), textAlign = TextAlign.Center) }
    for (kind in CalendarKind.entries) {
        item {
            val state = store.state(kind)
            val count = IcsCalendar.eventsOn(state.entries, LocalDate.now()).size
            Button(onClick = { open(kind) }, modifier = Modifier.fillMaxWidth(),
                icon = { Icon(if (kind == CalendarKind.COURSES) Icons.Filled.Schedule else Icons.Filled.CalendarMonth, null) },
                label = { Text(stringResource(kind.titleRes)) },
                secondaryLabel = { Text(if (state.loading && state.entries.isEmpty()) stringResource(R.string.updating) else if (count == 0) stringResource(R.string.no_events_today) else pluralStringResource(R.plurals.today_events, count, count)) },
            )
        }
    }
}

@Composable
private fun CalendarScreen(kind: CalendarKind, store: CalendarStore, onOptions: () -> Unit, onPicker: () -> Unit, onDetail: (String) -> Unit) {
    val state = store.state(kind)
    val context = LocalContext.current
    val selected = ViewState.selected[kind] ?: LocalDate.now()
    val mode = ViewState.mode[kind] ?: CalendarMode.DAY
    SimpleList(scrollKey = "$kind-$mode-$selected") {
        item { Text(stringResource(kind.titleRes), style = MaterialTheme.typography.titleLarge, modifier = Modifier.fillMaxWidth(), textAlign = TextAlign.Center) }
        item { Button(onClick = onOptions, modifier = Modifier.fillMaxWidth(), label = { Text(stringResource(R.string.display_mode, stringResource(mode.titleRes))) }) }
        if (state.entries.isEmpty() && state.loading) item { Text(stringResource(R.string.updating_kind, stringResource(kind.titleRes))) }
        else if (state.entries.isEmpty() && state.error != null) {
            item { Text(stringResource(state.error)) }
            item { val scope = rememberCoroutineScope(); Button(onClick = { scope.launch { store.refresh() } }, label = { Text(stringResource(R.string.retry)) }) }
        } else {
            if (state.error != null) item { Text(stringResource(R.string.showing_cached), color = MaterialTheme.colorScheme.onSurfaceVariant) }
            when (mode) {
                CalendarMode.LIST -> agendaItems(state.entries, selected, onPicker, onDetail)
                CalendarMode.DAY -> {
                    item { DateControls(selected, CalendarMode.DAY, onPicker, { ViewState.selected = ViewState.selected.toMutableMap().apply { put(kind, selected.minusDays(1)) } }, { ViewState.selected = ViewState.selected.toMutableMap().apply { put(kind, selected.plusDays(1)) } }) }
                    val events = IcsCalendar.eventsOn(state.entries, selected)
                    if (kind == CalendarKind.COURSES && events.any { !it.allDay }) {
                        for (event in events.filter { it.allDay }) item { EventButton(event, onDetail) }
                        item { DayTimeline(events, selected, onDetail) }
                    } else eventItems(events, onDetail)
                }
                CalendarMode.WEEK -> {
                    item { DateControls(selected, CalendarMode.WEEK, onPicker, { ViewState.selected = ViewState.selected.toMutableMap().apply { put(kind, selected.minusWeeks(1)) } }, { ViewState.selected = ViewState.selected.toMutableMap().apply { put(kind, selected.plusWeeks(1)) } }) }
                    for (day in IcsCalendar.week(selected)) item {
                        val events = IcsCalendar.eventsOn(state.entries, day)
                        Button(onClick = { ViewState.selected = ViewState.selected.toMutableMap().apply { put(kind, day) }; ViewState.changeMode(context, kind, CalendarMode.DAY) },
                            modifier = Modifier.fillMaxWidth(), label = { Text(dayLabel(day, watchLocale())) }, secondaryLabel = {
                                Column {
                                    Text(if (events.isEmpty()) stringResource(R.string.no_classes) else pluralStringResource(R.plurals.first_class, events.size, events.size, formatTime(events.first().start, watchLocale())))
                                    WeekTimeline(events, day)
                                }
                            })
                    }
                }
                CalendarMode.MONTH -> {
                    item { DateControls(selected, CalendarMode.MONTH, onPicker, { ViewState.selected = ViewState.selected.toMutableMap().apply { put(kind, selected.minusMonths(1)) } }, { ViewState.selected = ViewState.selected.toMutableMap().apply { put(kind, selected.plusMonths(1)) } }) }
                    item { MonthGrid(kind, state.entries, selected) }
                }
            }
            if (selected != LocalDate.now() || mode == CalendarMode.LIST) item {
                Button(onClick = { ViewState.selected = ViewState.selected.toMutableMap().apply { put(kind, LocalDate.now()) } }, modifier = Modifier.fillMaxWidth(), label = { Text(stringResource(R.string.today)) })
            }
        }
    }
}

private val CalendarKind.titleRes: Int
    get() = when (this) {
        CalendarKind.COURSES -> R.string.class_schedule
        CalendarKind.SCHOOL -> R.string.academic_calendar
    }

private val CalendarMode.titleRes: Int
    get() = when (this) {
        CalendarMode.LIST -> R.string.mode_list
        CalendarMode.DAY -> R.string.mode_day
        CalendarMode.WEEK -> R.string.mode_week
        CalendarMode.MONTH -> R.string.mode_month
    }

@Composable
private fun CalendarEntry.displayTitle(): String =
    if (usesDefaultTitle) stringResource(R.string.untitled_event) else title

@Composable
private fun watchLocale(): Locale = LocalConfiguration.current.locales[0]

private fun shortDate(day: LocalDate, locale: Locale): String =
    day.format(DateTimeFormatter.ofPattern(if (locale.language == "zh") "M月d日" else "MMM d", locale))

private fun dayLabel(day: LocalDate, locale: Locale): String =
    "${shortDate(day, locale)} ${day.dayOfWeek.getDisplayName(TextStyle.SHORT, locale)}"

private fun formatTime(time: java.time.ZonedDateTime, locale: Locale): String =
    time.format(DateTimeFormatter.ofLocalizedTime(FormatStyle.SHORT).withLocale(locale))

internal fun eventRange(event: CalendarEntry, locale: Locale, allDayLabel: String): String {
    val startDay = event.start.toLocalDate()
    if (event.allDay) {
        val endDay = event.end.minusNanos(1).toLocalDate()
        val first = shortDate(startDay, locale)
        return if (startDay == endDay) "$first · $allDayLabel"
        else "$first – ${shortDate(endDay, locale)} · $allDayLabel"
    }
    val endDay = event.end.toLocalDate()
    val startTime = formatTime(event.start, locale)
    val endTime = formatTime(event.end, locale)
    return if (startDay == endDay) "$startTime–$endTime"
    else "${dayLabel(startDay, locale)} $startTime – ${dayLabel(endDay, locale)} $endTime"
}

@Composable
private fun DateControls(day: LocalDate, mode: CalendarMode, picker: () -> Unit, previous: () -> Unit, next: () -> Unit) {
    val locale = watchLocale()
    val previousLabel = stringResource(when (mode) {
        CalendarMode.MONTH -> R.string.previous_month
        CalendarMode.WEEK -> R.string.previous_week
        else -> R.string.previous_day
    })
    val nextLabel = stringResource(when (mode) {
        CalendarMode.MONTH -> R.string.next_month
        CalendarMode.WEEK -> R.string.next_week
        else -> R.string.next_day
    })
    val fullDate = day.format(DateTimeFormatter.ofLocalizedDate(FormatStyle.LONG).withLocale(locale))
    val dateLabel = stringResource(R.string.choose_date_label, fullDate)
    val title = if (mode == CalendarMode.MONTH)
        day.format(DateTimeFormatter.ofPattern(if (locale.language == "zh") "yyyy年M月" else "MMM yyyy", locale))
    else dayLabel(day, locale)
    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
        Button(onClick = previous, modifier = Modifier.size(42.dp).semantics { contentDescription = previousLabel }, label = { Text("‹") })
        Text(title, modifier = Modifier.weight(1f).clickable(onClick = picker).semantics { contentDescription = dateLabel },
            textAlign = TextAlign.Center, maxLines = 2, style = MaterialTheme.typography.labelMedium)
        Button(onClick = next, modifier = Modifier.size(42.dp).semantics { contentDescription = nextLabel }, label = { Text("›") })
    }
}

private fun LazyListScope.agendaItems(source: List<CalendarEntry>, selected: LocalDate, picker: () -> Unit, detail: (String) -> Unit) {
    item { Button(onClick = picker, modifier = Modifier.fillMaxWidth(),
        label = { Text(stringResource(R.string.choose_date)) }, secondaryLabel = { Text(dayLabel(selected, watchLocale())) }) }
    val events = IcsCalendar.agenda(source, selected)
    if (events.isEmpty()) item { Text(stringResource(R.string.no_events)) }
    var last: LocalDate? = null
    for (event in events) {
        val day = event.start.toLocalDate()
        if (day != last) item { Text(dayLabel(day, watchLocale()), color = MaterialTheme.colorScheme.primary) }
        item { EventButton(event, detail) }
        last = day
    }
}

private fun LazyListScope.eventItems(events: List<CalendarEntry>, detail: (String) -> Unit) {
    if (events.isEmpty()) item { Text(stringResource(R.string.no_events_on_day)) }
    for (event in events) item { EventButton(event, detail) }
}

@Composable
private fun EventButton(event: CalendarEntry, detail: (String) -> Unit) {
    Button(onClick = { detail(event.id) }, modifier = Modifier.fillMaxWidth(), label = {
        Text(event.displayTitle(), maxLines = 3, overflow = TextOverflow.Ellipsis)
    }, secondaryLabel = { Text(eventRange(event, watchLocale(), stringResource(R.string.all_day)), maxLines = 2) })
}

internal data class TimelineSlot(val event: CalendarEntry, val lane: Int, val lanes: Int)

internal fun timelineSlots(events: List<CalendarEntry>): List<TimelineSlot> {
    val sorted = events.filter { !it.allDay }.sortedBy { it.start.toInstant() }
    val output = mutableListOf<TimelineSlot>()
    val group = mutableListOf<Pair<CalendarEntry, Int>>()
    val ends = mutableListOf<java.time.Instant>()
    var groupEnd: java.time.Instant? = null
    fun flush() {
        if (group.isNotEmpty()) output += group.map { TimelineSlot(it.first, it.second, ends.size) }
        group.clear(); ends.clear(); groupEnd = null
    }
    for (event in sorted) {
        if (groupEnd != null && !event.start.toInstant().isBefore(groupEnd)) flush()
        val lane = ends.indexOfFirst { !it.isAfter(event.start.toInstant()) }.let { if (it < 0) ends.size else it }
        if (lane == ends.size) ends += event.end.toInstant() else ends[lane] = event.end.toInstant()
        group += event to lane
        if (groupEnd == null || event.end.toInstant().isAfter(groupEnd)) groupEnd = event.end.toInstant()
    }
    flush()
    return output
}

@Composable
private fun DayTimeline(events: List<CalendarEntry>, selected: LocalDate, detail: (String) -> Unit) {
    val slots = timelineSlots(events)
    val first = min(8, slots.minOf { displayMinutes(it.event, selected).first / 60 })
    val last = max(20, slots.maxOf { ceil(displayMinutes(it.event, selected).second / 60.0).toInt() }).coerceAtMost(24)
    val row = 42.dp
    BoxWithConstraints(Modifier.fillMaxWidth().height(row * (last - first) + 12.dp)) {
        val area = maxWidth - 30.dp
        for (hour in first..last) {
            val y = row * (hour - first)
            Text("%02d".format(hour), fontSize = 10.sp, color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.offset(y = y).width(25.dp))
            Box(Modifier.offset(x = 29.dp, y = y + 7.dp).width(area).height(1.dp).background(MaterialTheme.colorScheme.outlineVariant))
        }
        for (slot in slots) {
            val event = slot.event
            val (startMinute, endMinute) = displayMinutes(event, selected)
            val y = row * ((startMinute - first * 60) / 60f)
            val height = max(32f, (endMinute - startMinute) / 60f * 42f - 2f).dp
            val laneWidth = area / slot.lanes
            Column(Modifier.offset(x = 30.dp + laneWidth * slot.lane, y = y).width(laneWidth - 2.dp)
                .height(height).background(MaterialTheme.colorScheme.primaryContainer, RoundedCornerShape(6.dp))
                .clickable { detail(event.id) }.padding(4.dp)) {
                Text(event.displayTitle(), fontSize = 11.sp, color = MaterialTheme.colorScheme.onPrimaryContainer,
                    maxLines = if (height > 60.dp) 3 else 1, overflow = TextOverflow.Ellipsis)
                Text(formatTime(event.start, watchLocale()), fontSize = 9.sp, color = MaterialTheme.colorScheme.onPrimaryContainer)
            }
        }
    }
}

internal fun displayMinutes(event: CalendarEntry, selected: LocalDate): Pair<Int, Int> {
    val start = if (event.start.toLocalDate().isBefore(selected)) 0 else event.start.hour * 60 + event.start.minute
    val end = if (event.end.toLocalDate().isAfter(selected)) 24 * 60 else event.end.hour * 60 + event.end.minute
    return start to end.coerceAtLeast(start + 1)
}

@Composable
private fun MonthGrid(kind: CalendarKind, entries: List<CalendarEntry>, selected: LocalDate) {
    val context = LocalContext.current
    val locale = watchLocale()
    Column(modifier = Modifier.fillMaxWidth().padding(horizontal = 18.dp), verticalArrangement = Arrangement.spacedBy(2.dp)) {
        Row { for (weekday in DayOfWeek.entries) Text(weekday.getDisplayName(TextStyle.NARROW, locale), modifier = Modifier.weight(1f), textAlign = TextAlign.Center, fontSize = 10.sp) }
        for (week in IcsCalendar.month(selected).chunked(7)) {
            Row {
                for (day in week) {
                    val count = day?.let { IcsCalendar.eventsOn(entries, it).size } ?: 0
                    val dateDescription = if (day == null) "" else pluralStringResource(
                        R.plurals.day_accessibility, count, shortDate(day, locale), count,
                    )
                    Box(modifier = Modifier.weight(1f).height(31.dp).then(if (day != null) Modifier.clickable {
                        ViewState.selected = ViewState.selected.toMutableMap().apply { put(kind, day) }
                        ViewState.changeMode(context, kind, CalendarMode.DAY)
                    }.semantics { contentDescription = dateDescription } else Modifier), contentAlignment = Alignment.Center) {
                        if (day != null) {
                            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                Text("${day.dayOfMonth}", fontSize = 11.sp, color = if (day == LocalDate.now()) MaterialTheme.colorScheme.primary else Color.Unspecified)
                                if (count > 0) Box(Modifier.size(3.dp).background(MaterialTheme.colorScheme.tertiary, CircleShape))
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun WeekTimeline(events: List<CalendarEntry>, day: LocalDate) {
    val background = MaterialTheme.colorScheme.surfaceContainerHigh
    val foreground = MaterialTheme.colorScheme.primary
    Canvas(Modifier.fillMaxWidth().height(5.dp)) {
        drawRoundRect(background, cornerRadius = CornerRadius(size.height / 2))
        for (event in events.filter { !it.allDay }) {
            val (startMinute, endMinute) = displayMinutes(event, day)
            val start = ((startMinute - 360) / 960f).coerceIn(0f, 1f)
            val end = ((endMinute - 360) / 960f).coerceIn(0f, 1f)
            if (end > start) drawRoundRect(foreground, topLeft = Offset(size.width * start, 0f),
                size = Size(size.width * (end - start), size.height), cornerRadius = CornerRadius(size.height / 2))
        }
    }
}

@Composable
private fun OptionsScreen(kind: CalendarKind, store: CalendarStore, back: () -> Unit, picker: () -> Unit) {
    val context = LocalContext.current
    SimpleList {
        item { Text(stringResource(R.string.display_options), style = MaterialTheme.typography.titleMedium) }
        for (mode in CalendarMode.entries.filter { kind == CalendarKind.COURSES || it != CalendarMode.WEEK }) item {
            Button(onClick = { ViewState.changeMode(context, kind, mode); back() },
                modifier = Modifier.fillMaxWidth(), label = { Text(if (ViewState.mode[kind] == mode) "✓ ${stringResource(mode.titleRes)}" else stringResource(mode.titleRes)) })
        }
        item { Button(onClick = picker, modifier = Modifier.fillMaxWidth(), label = { Text(stringResource(R.string.choose_date)) }) }
        item { val scope = rememberCoroutineScope(); Button(onClick = { scope.launch { store.refresh() }; back() }, modifier = Modifier.fillMaxWidth(), label = { Text(stringResource(R.string.refresh)) }) }
        store.state(kind).updatedAt?.let { updated -> item { Text(stringResource(R.string.updated_at, DateTimeFormatter.ofLocalizedDateTime(FormatStyle.SHORT)
            .withLocale(watchLocale()).withZone(java.time.ZoneId.systemDefault()).format(updated))) } }
    }
}

@Composable
private fun DatePickerScreen(kind: CalendarKind, back: () -> Unit) {
    DatePicker(initialDate = ViewState.selected[kind] ?: LocalDate.now(), onDatePicked = { date ->
        ViewState.selected = ViewState.selected.toMutableMap().apply { put(kind, date) }
        back()
    })
}

@Composable
private fun EventDetail(event: CalendarEntry) = SimpleList {
    item { Text(event.displayTitle(), style = MaterialTheme.typography.titleMedium) }
    item { Text(dayLabel(event.start.toLocalDate(), watchLocale())) }
    item { Text(eventRange(event, watchLocale(), stringResource(R.string.all_day))) }
    event.location?.let { item { Text(it) } }
    event.notes?.let { item { Text(it) } }
}

@Composable
private fun SimpleList(scrollKey: Any? = null, content: androidx.compose.foundation.lazy.LazyListScope.() -> Unit) {
    val state = rememberLazyListState()
    val focusRequester = remember { FocusRequester() }
    val lifecycle = LocalLifecycleOwner.current
    LaunchedEffect(Unit) { focusRequester.requestFocus() }
    LaunchedEffect(scrollKey) { if (scrollKey != null) state.scrollToItem(0) }
    DisposableEffect(lifecycle, focusRequester) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_RESUME) focusRequester.requestFocus()
        }
        lifecycle.lifecycle.addObserver(observer)
        onDispose { lifecycle.lifecycle.removeObserver(observer) }
    }
    ScreenScaffold(scrollState = state) { padding ->
        LazyColumn(state = state, contentPadding = PaddingValues(start = 20.dp, end = 20.dp, top = padding.calculateTopPadding(), bottom = padding.calculateBottomPadding()),
            verticalArrangement = Arrangement.spacedBy(7.dp), modifier = Modifier.fillMaxSize()
                .rotaryScrollable(RotaryScrollableDefaults.behavior(state), focusRequester)
                .focusRequester(focusRequester).focusable(), content = content)
    }
}
