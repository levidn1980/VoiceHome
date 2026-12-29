import SwiftUI

/// Built-in content. Edit freely — add categories or phrases here.
/// Commands are written the way people actually talk, which works for both
/// Google Assistant and Gemini for Home.
enum CommandCatalog {

    static let defaultQuickCommands: [QuickCommand] = [
        QuickCommand(title: "Lights On", phrase: "Turn on the lights", symbol: "lightbulb.fill", familyLabel: "Bật đèn"),
        QuickCommand(title: "Lights Off", phrase: "Turn off the lights", symbol: "lightbulb", familyLabel: "Tắt đèn"),
        QuickCommand(title: "Music", phrase: "Play some relaxing music", symbol: "music.note", familyLabel: "Mở nhạc"),
        QuickCommand(title: "Stop", phrase: "Stop", symbol: "stop.fill", familyLabel: "Dừng lại"),
        QuickCommand(title: "Volume Up", phrase: "Turn it up", symbol: "speaker.wave.3.fill", familyLabel: "To lên"),
        QuickCommand(title: "Volume Down", phrase: "Turn it down", symbol: "speaker.wave.1.fill", familyLabel: "Nhỏ xuống"),
        QuickCommand(title: "Weather", phrase: "What's the weather like today?", symbol: "cloud.sun.fill", familyLabel: "Thời tiết"),
        QuickCommand(title: "Time", phrase: "What time is it?", symbol: "clock.fill", familyLabel: "Mấy giờ rồi"),
        QuickCommand(title: "TV On", phrase: "Turn on the TV", symbol: "tv", familyLabel: "Bật TV"),
    ]

    static let defaultRoutines: [Routine] = [
        Routine(name: "Good Night", symbol: "moon.stars.fill",
                steps: ["Turn off all the lights", "Set an alarm for 6 AM tomorrow", "Play relaxing music for 30 minutes"],
                familyLabel: "Đi ngủ"),
        Routine(name: "Good Morning", symbol: "sun.max.fill",
                steps: ["Turn on the lights", "What's the weather like today?", "What's on my calendar today?"],
                familyLabel: "Chào buổi sáng"),
        Routine(name: "Movie Time", symbol: "film.fill",
                steps: ["Dim the living room lights to 20 percent", "Turn on the TV"],
                familyLabel: "Xem phim"),
        Routine(name: "Leaving Home", symbol: "door.left.hand.open",
                steps: ["Turn off all the lights", "Turn off the TV", "Lock the front door"],
                familyLabel: "Ra khỏi nhà"),
    ]

    static let defaultRooms: [Room] = [
        Room(name: "Living room", devices: ["lights", "TV"]),
        Room(name: "Bedroom", devices: ["lights", "fan"]),
        Room(name: "Kitchen", devices: ["lights"]),
    ]

    static let routineSymbols = [
        "moon.stars.fill", "sun.max.fill", "film.fill", "door.left.hand.open", "house.fill",
        "fork.knife", "bed.double.fill", "figure.walk", "music.note", "sparkles",
        "cup.and.saucer.fill", "book.fill", "figure.and.child.holdinghands", "leaf.fill",
    ]

    static let deviceSuggestions = ["lights", "lamp", "TV", "speaker", "fan", "air conditioner", "plug", "blinds"]

    static let categories: [CommandCategory] = [
        CommandCategory(id: "lights", title: "Lights", symbol: "lightbulb.fill", color: Palette.yellow, commands: [
            "Turn on the lights", "Turn off all the lights", "Dim the lights to 30 percent",
            "Make the lights brighter", "Make the lights warm white", "Turn the lights blue",
            "Turn off the lights in 10 minutes", "Are any lights still on?",
        ]),
        CommandCategory(id: "climate", title: "Climate", symbol: "thermometer.medium", color: Palette.orange, commands: [
            "What's the temperature inside?", "Set the thermostat to 24 degrees",
            "Make it 2 degrees warmer", "Make it 2 degrees cooler", "Turn on the fan",
            "Turn off the air conditioner", "Is it humid in here?",
        ]),
        CommandCategory(id: "music", title: "Music & Audio", symbol: "music.note", color: Palette.pink, commands: [
            "Play some relaxing music", "Play jazz", "Play my favourite playlist", "Skip this song",
            "Go back to the previous song", "What song is this?", "Play white noise",
            "Play rain sounds for one hour", "Turn it up", "Turn it down", "Pause", "Resume",
        ]),
        CommandCategory(id: "tv", title: "TV & Video", symbol: "tv.fill", color: Palette.purple, commands: [
            "Turn on the TV", "Turn off the TV", "Pause the TV", "Resume on the TV",
            "Play YouTube on the TV", "Turn on subtitles", "Skip forward 30 seconds", "Mute the TV",
        ]),
        CommandCategory(id: "timers", title: "Timers & Alarms", symbol: "timer", color: Palette.red, commands: [
            "Set a timer for 10 minutes", "Set a pasta timer for 9 minutes", "How much time is left?",
            "Cancel the timer", "Wake me up at 6 AM", "Set an alarm for 7 AM every weekday",
            "What alarms do I have?", "Snooze for 10 minutes", "Cancel my alarm",
        ]),
        CommandCategory(id: "info", title: "Weather & Info", symbol: "cloud.sun.fill", color: Palette.blue, commands: [
            "What's the weather like today?", "Will it rain tomorrow?", "Do I need an umbrella?",
            "What's the weather this weekend?", "What time is it?", "What's the news?",
            "How's the traffic to work?", "How many grams in a cup of flour?",
        ]),
        CommandCategory(id: "plans", title: "Calendar & Lists", symbol: "calendar", color: Palette.green, commands: [
            "What's on my calendar today?", "What's my next event?", "Add milk to my shopping list",
            "What's on my shopping list?", "Remind me to take my medicine at 8 PM",
            "Remind me to call Mom tomorrow at 9 AM", "What are my reminders?",
        ]),
        CommandCategory(id: "family", title: "Family & Calls", symbol: "person.2.fill", color: Palette.pink, commands: [
            "Broadcast dinner is ready", "Broadcast time to wake up", "Call Mom",
            "Find my phone", "Tell me a bedtime story", "Tell me a joke",
            "Play a game for kids", "How do you say thank you in Vietnamese?",
        ]),
        CommandCategory(id: "security", title: "Doors & Cameras", symbol: "lock.fill", color: Palette.red, commands: [
            "Lock the front door", "Is the front door locked?", "Show the front door camera",
            "Show the backyard camera on the TV", "Who was at the door?",
        ]),
        CommandCategory(id: "gemini", title: "Speak Naturally", symbol: "sparkles", color: Palette.purple, commands: [
            "Turn off all the lights except the bedroom",
            "Dim the lights and set the temperature to 24 degrees",
            "It's a bit cold in here, warm it up a little",
            "Start a timer for soft-boiled eggs",
            "Play something calm for studying and turn the volume down",
            "Add everything I need for pancakes to my shopping list",
            "What did the camera see in the driveway this afternoon?",
            "Let's chat",
        ], needsGemini: true),
    ]

    static let templates: [CommandTemplate] = [
        CommandTemplate(id: "lights", title: "Room lights", pattern: "Turn {on or off} the {room} lights", symbol: "lightbulb"),
        CommandTemplate(id: "brightness", title: "Light brightness", pattern: "Set the {room} lights to {percent} percent", symbol: "sun.max"),
        CommandTemplate(id: "timer", title: "Named timer", pattern: "Set a {minutes} minute timer for {name}", symbol: "timer"),
        CommandTemplate(id: "alarm", title: "Alarm", pattern: "Wake me up at {time}", symbol: "alarm"),
        CommandTemplate(id: "music", title: "Play music", pattern: "Play {song or artist} on the {speaker}", symbol: "music.note"),
        CommandTemplate(id: "thermostat", title: "Thermostat", pattern: "Set the thermostat to {degrees} degrees", symbol: "thermometer.medium"),
        CommandTemplate(id: "reminder", title: "Reminder", pattern: "Remind me to {task} at {time}", symbol: "checklist"),
        CommandTemplate(id: "list", title: "Shopping list", pattern: "Add {item} to my shopping list", symbol: "cart"),
        CommandTemplate(id: "weather", title: "Weather in a city", pattern: "What's the weather like in {city}?", symbol: "cloud.sun"),
        CommandTemplate(id: "broadcast", title: "Broadcast", pattern: "Broadcast {message}", symbol: "megaphone"),
    ]

    static var commandCount: Int { categories.reduce(0) { $0 + $1.commands.count } }
}
