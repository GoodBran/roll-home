import Foundation

/// Time makes a button available. Only a request spends a hint.
struct HintPlan {
    enum Step: String {
        case first = "Hint"
        case second = "Another hint"
        case example = "Show me"
    }

    private var next: Step? = .first
    private var availableAt: TimeInterval

    init(level: Level) {
        // Leave the whole timed challenge to the player, including longer late boards.
        availableAt = level.isPlain ? .infinity : max(20, level.silverTime)
    }

    func offer(at seconds: TimeInterval) -> Step? {
        seconds > availableAt ? next : nil
    }

    mutating func request(at seconds: TimeInterval) -> Step? {
        guard let step = offer(at: seconds) else { return nil }
        switch step {
        case .first:
            next = .second
            availableAt = seconds + 8
        case .second:
            next = .example
            availableAt = seconds + 12
        case .example:
            next = nil
        }
        return step
    }
}

extension Twist {
    /// When a mechanic returns, the puzzle is about planning around it.
    var returningClues: (first: String, second: String) {
        switch self {
        case .shadow:  return ("Trace the empty space.", "Which dark patch makes a good stop?")
        case .pillow:  return ("The long way might be quicker.", "Which soft edge sends you back?")
        case .arrows:  return ("Some turns cost nothing.", "Look beyond the first turn.")
        case .twins:   return ("Where did you leave your friend?", "Where could one stop the other?")
        case .liar:    return ("What have you proved so far?", "Test the gaps as well as the blocks.")
        case .dice:    return ("Same square, different face?", "Which side will end up on top?")
        case .dark:    return ("A map starts with familiar edges.", "Where can you line up with the glow?")
        case .fold:    return ("Timing matters.", "Where would the hole land from here?")
        case .wrap:    return ("Even a long trip needs a stop.", "Which lanes end beyond the edge?")
        case .runaway: return ("A detour can buy you time.", "What changes on a round trip?")
        default:       return clues
        }
    }

    /// First invite a closer look, then narrow the search. Neither gives a direction.
    var clues: (first: String, second: String) {
        switch self {
        case .none:      return ("Where could the last roll start?", "Work back from the hole.")
        case .flip:      return ("Which way is the ceiling?", "Compare a climb with a trip across.")
        case .mirror:    return ("Ever written your name on glass?", "Watch a sideways roll closely.")
        case .reverse:   return ("The marble has a contrary streak.", "Compare your finger to its trail.")
        case .turn:      return ("Think of a clock face.", "How far is noon from three?")
        case .spin:      return ("That worked a moment ago.", "Count the rolls between repeats.")
        case .lag:       return ("Was that an echo?", "What did you ask for last time?")
        case .step:      return ("The floor has a rhythm.", "How long is a single roll?")
        case .wrap:      return ("Does this place have a border?", "Follow one row all the way round.")
        case .liar:      return ("A knock is worth a closer look.", "Which walls have you tested?")
        case .dark:      return ("A bump can be a landmark.", "Remember where each roll stops.")
        case .runaway:   return ("It has a favourite route.", "Where will it be one roll from now?")
        case .twins:     return ("Which one had the last turn?", "Watch their eyes after each roll.")
        case .whoshome:  return ("Someone is looking back.", "Where would you put a fingertip?")
        case .dice:      return ("The hole is a picky eater.", "Compare the rim to the top face.")
        case .shadow:    return ("Something is off about the light.", "What darkens when you bump it?")
        case .arrows:    return ("Who put up those signs?", "Watch one exit very closely.")
        case .pillow:    return ("Soft landings are tricky.", "Where do you end up after a boing?")
        case .peel:      return ("How thick is the board?", "Which edge catches the light?")
        case .bigscreen: return ("Something is out of frame.", "Which way has more room?")
        case .fold:      return ("That line looks well worn.", "What would line up across it?")
        case .tilt:      return ("Is the table level?", "Does the low side always win?")
        case .sleepy:    return ("That must be quite a dream.", "A bumpy ride might interrupt it.")
        case .breeze:    return ("It feels stuffy down here.", "A feather has to come down too.")
        case .shy:       return ("The marble feels watched.", "Where would a phone keep its eyes?")
        case .snap:      return ("It has a good side.", "How would you keep this moment?")
        case .patient:   return ("It likes a little peace.", "Who gets a turn after you?")
        case .away:      return ("It behaves differently in private.", "What else is on your phone?")
        case .upside:    return ("Look at that little smile.", "How would you see eye to eye?")
        case .facedown:  return ("Even the moon gets a night off.", "Where could the screen find shade?")
        case .charge:    return ("Running on empty?", "A little steady contact might help.")
        case .meta:      return ("This place feels familiar.", "Have you looked beyond the tray?")
        }
    }
}

extension Control {
    var clues: (first: String, second: String)? {
        switch self {
        case .swipe: return nil
        case .boomerang: return ("Every trip has two halves.", "Where was your finger at the start?")
        case .handoff: return ("Both ends want a turn.", "Who had the last word?")
        case .sling: return ("Feel the tension?", "How does an archer aim?")
        case .tap: return ("The whole tray is a drum.", "Which side did you strike?")
        case .pin: return ("It needs a steady hand.", "Can you keep it company as you steer?")
        case .anchor: return ("Where does a journey end?", "Try beginning there.")
        case .chase: return ("The controls keep moving.", "Find the new grip and pull back.")
        case .cross: return ("Imagine a diagonal mirror.", "Which two edges trade places?")
        case .alternate: return ("Check your rhythm.", "Compare odd rolls with even ones.")
        case .counterturn: return ("The clock is running strangely.", "Which hour comes before twelve?")
        }
    }
}

extension Trick {
    var clues: (first: String, second: String) {
        switch self {
        case .missing: return ("No one keeps the controls.", "Who started the last roll?")
        case .stage: return ("It's shy in the spotlight.", "Don't let it out of your sight.")
        case .escape: return ("There's room around the edges.", "Where do the lonely blocks stand?")
        case .victory: return ("Check the small print.", "Does that button have a dent?")
        case .quake: return ("One block feels loose.", "What would rattle the dishes?")
        case .bridge: return ("Short one tile?", "Something above you fits.")
        case .deja: return ("Didn't we just do this?", "What was your very last move?")
        case .gravity: return ("Which part is standing still?", "Find level ground between moves.")
        case .jealous: return ("Two is a crowd.", "The blue one likes lightning.")
        case .erase: return ("Is all that ink permanent?", "How would you clean a smudge?")
        case .rewind: return ("A clock has a centre.", "What if its hand went the other way?")
        case .lock: return ("A safe has a favourite rhythm.", "Listen for a click before turning back.")
        case .flatten: return ("A very low ceiling.", "Two knocks might do it.")
        case .restart: return ("Have you counted the walls?", "Count again after a fresh start.")
        case .eclipse: return ("The sky needs an eclipse.", "What if two moons overlapped?")
        case .sticker: return ("The rim is curling.", "Which end of the trip is loose?")
        case .loading: return ("That dot has eyes.", "Try catching it on the way past.")
        case .tutorial: return ("Would you trust your guide?", "Check the other end of that line.")
        case .shrink: return ("Size matters.", "Can you zoom out on just one thing?")
        case .title: return ("Home looks familiar.", "Which letter could swallow a marble?")
        }
    }
}
