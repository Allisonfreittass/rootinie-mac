import Foundation

enum Mood: String, Codable, CaseIterable, Identifiable {
    case great, flow, tired, frustrated

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .great: "✨"
        case .flow: "🌊"
        case .tired: "😮‍💨"
        case .frustrated: "😤"
        }
    }

    var label: String {
        switch self {
        case .great: "Ótimo"
        case .flow: "No flow"
        case .tired: "Cansado"
        case .frustrated: "Frustrado"
        }
    }
}

enum BreakKind: String, Codable, CaseIterable, Identifiable {
    case water, eyes, breathe

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .water: "drop.fill"
        case .eyes: "eye"
        case .breathe: "wind"
        }
    }

    var tone: Tone {
        switch self {
        case .water: .water
        case .eyes: .eyes
        case .breathe: .breathe
        }
    }

    /// Nome no meio da frase: "pausa de água".
    var name: String {
        switch self {
        case .water: "água"
        case .eyes: "olhos"
        case .breathe: "respiração"
        }
    }

    /// Nome sozinho, como título ou rótulo.
    var title: String {
        switch self {
        case .water: "Água"
        case .eyes: "Descanso dos olhos"
        case .breathe: "Respiração"
        }
    }

    /// Explicação curta usada nos ajustes.
    var detail: String {
        switch self {
        case .water: "Um copo d’água de tempos em tempos."
        case .eyes: "20 segundos olhando para longe (regra 20-20-20)."
        case .breathe: "Um minuto de respiração guiada, no ritmo 4-4-6."
        }
    }

    var notificationTitle: String {
        switch self {
        case .water: "Hora da água 💧"
        case .eyes: "Descanse os olhos 👀"
        case .breathe: "Um minuto pra respirar 🍃"
        }
    }

    func notificationBody(activeMinutes: Int) -> String {
        let lead = activeMinutes >= 10 ? "\(Fmt.minutes(activeMinutes)) sem pausa. " : ""
        switch self {
        case .water: return lead + "A capi já está no ofurô. Levante, encha o copo e volte."
        case .eyes: return lead + "Olhe para algo a uns 6 metros por 20 segundos."
        case .breathe: return lead + "Inspire 4s, segure 4s, solte 6s. Três vezes e pronto."
        }
    }
}

enum BreakAction: String, Codable {
    case done, snoozed, skipped
}

struct BreakRecord: Codable, Equatable {
    var kind: BreakKind
    var action: BreakAction
    var at: Date
}

/// Tudo o que o app guarda sobre um dia. `day` é a data local no formato yyyy-MM-dd.
struct DayEntry: Codable, Equatable, Identifiable {
    var day: String
    var mood: Mood?
    var journal: String = ""
    var tomorrowNote: String = ""
    var screenTimeSec: Int = 0
    var focusTask: String?
    var focusCompleted: Bool?
    var waterGlasses: Int = 0
    var breaks: [BreakRecord] = []

    var id: String { day }

    init(day: String) {
        self.day = day
    }

    var hasContent: Bool {
        mood != nil || !journal.trimmed.isEmpty || !tomorrowNote.trimmed.isEmpty
    }
}

struct DaySlot: Identifiable {
    let key: String
    let date: Date
    let entry: DayEntry?
    let isToday: Bool

    var id: String { key }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
