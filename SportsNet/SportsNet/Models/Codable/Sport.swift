//
//  Sport.swift
//  SportsNet
//
//  Created by Rikki on 10/10/2025.
//

public struct Sport: Codable, Equatable, DropdownDisplayable {
    let id: String
    let name: String
    public var displayName: String {name}
    
    public static func == (lhs: Sport, rhs: Sport) -> Bool {
        return lhs.id == rhs.id
    }
}



public enum SportTypes: String, CaseIterable {
    // Ball Sports
    case soccer
    case american_football
    case rugby_union
    case rugby_league
    case australian_rules
    case gaelic_football
    case basketball
    case baseball
    case softball
    case cricket
    case field_hockey
    case ice_hockey
    case floorball
    case lacrosse
    case handball
    case volleyball
    case beach_volleyball
    case table_tennis
    case badminton
    case squash
    case pickleball
    case padel
    case racquetball
    case polo
    case water_polo
    case golf
    case bowling
    case billiards
    case dodgeball
    case bocce
    case tennis
    
    // Athletics & Running
    case track_and_field
    case sprinting
    case marathon
    case cross_country
    case trail_running
    case hurdles
    case race_walking
    case relay
    
    // Strength, Fitness & Combat
    case weightlifting
    case powerlifting
    case crossfit
    case bodybuilding
    case gymnastics
    case calisthenics
    case wrestling
    case boxing
    case kickboxing
    case muay_thai
    case mma
    case judo
    case bjj
    case karate
    case taekwondo
    case kung_fu
    case fencing
    case capoeira
    
    // Traditional / Regional Combat
    case sumo
    case sambo
    case savate
    case silat
    case lethwei
    case kalaripayattu
    
    // Outdoor & Adventure
    case rock_climbing
    case bouldering
    case mountaineering
    case hiking
    case camping
    case archery
    case shooting
    case orienteering
    case paintball
    case airsoft
    case obstacle_racing
    
    // Water Sports
    case swimming
    case diving
    case surfing
    case windsurfing
    case kitesurfing
    case sailing
    case rowing
    case canoeing
    case kayaking
    case jet_skiing
    case water_skiing
    case wakeboarding
    case snorkeling
    case scuba_diving
    case fishing
    
    // Winter Sports
    case skiing
    case snowboarding
    case ice_skating
    case figure_skating
    case curling
    case bobsleigh
    case luge
    case skeleton
    
    // Wheels, Motors & Extreme
    case cycling
    case mountain_biking
    case bmx
    case skateboarding
    case roller_skating
    case motocross
    case formula1
    case kart_racing
    case drifting
    
    // Precision & Target
    case darts
    case snooker
    case cornhole
    case horseshoes
    case lawn_bowls
    case petanque
    
    // Mind & Strategy
    case chess
    case esports
    case bridge
    case poker
    case go_game
    case mahjong
    
    // Other & Emerging
    case ultimate_frisbee
    case disc_golf
    case teqball
    case footvolley
    case bossaball
    case parkour
    case freerunning
    case slacklining
    case drone_racing
    case quidditch
    case arm_wrestling
    
    public var displayName: String {
        switch self {
        // Ball Sports
        case .soccer: return "Soccer"
        case .tennis: return "Tennis"
        case .american_football: return "American Football"
        case .rugby_union: return "Rugby Union"
        case .rugby_league: return "Rugby League"
        case .australian_rules: return "Australian Rules Football"
        case .gaelic_football: return "Gaelic Football"
        case .basketball: return "Basketball"
        case .baseball: return "Baseball"
        case .softball: return "Softball"
        case .cricket: return "Cricket"
        case .field_hockey: return "Field Hockey"
        case .ice_hockey: return "Ice Hockey"
        case .floorball: return "Floorball"
        case .lacrosse: return "Lacrosse"
        case .handball: return "Handball"
        case .volleyball: return "Volleyball"
        case .beach_volleyball: return "Beach Volleyball"
        case .table_tennis: return "Table Tennis"
        case .badminton: return "Badminton"
        case .squash: return "Squash"
        case .pickleball: return "Pickleball"
        case .padel: return "Padel"
        case .racquetball: return "Racquetball"
        case .polo: return "Polo"
        case .water_polo: return "Water Polo"
        case .golf: return "Golf"
        case .bowling: return "Bowling"
        case .billiards: return "Billiards"
        case .dodgeball: return "Dodgeball"
        case .bocce: return "Bocce"
        
        // Athletics
        case .track_and_field: return "Track and Field"
        case .sprinting: return "Sprinting"
        case .marathon: return "Marathon"
        case .cross_country: return "Cross Country Running"
        case .trail_running: return "Trail Running"
        case .hurdles: return "Hurdles"
        case .race_walking: return "Race Walking"
        case .relay: return "Relay"
        
        // Combat / Fitness
        case .weightlifting: return "Weightlifting"
        case .powerlifting: return "Powerlifting"
        case .crossfit: return "CrossFit"
        case .bodybuilding: return "Bodybuilding"
        case .gymnastics: return "Gymnastics"
        case .calisthenics: return "Calisthenics"
        case .wrestling: return "Wrestling"
        case .boxing: return "Boxing"
        case .kickboxing: return "Kickboxing"
        case .muay_thai: return "Muay Thai"
        case .mma: return "Mixed Martial Arts (MMA)"
        case .judo: return "Judo"
        case .bjj: return "Brazilian Jiu-Jitsu"
        case .karate: return "Karate"
        case .taekwondo: return "Taekwondo"
        case .kung_fu: return "Kung Fu"
        case .fencing: return "Fencing"
        case .capoeira: return "Capoeira"
        
        // Traditional Combat
        case .sumo: return "Sumo"
        case .sambo: return "Sambo"
        case .savate: return "Savate"
        case .silat: return "Silat"
        case .lethwei: return "Lethwei"
        case .kalaripayattu: return "Kalaripayattu"
        
        // Outdoor
        case .rock_climbing: return "Rock Climbing"
        case .bouldering: return "Bouldering"
        case .mountaineering: return "Mountaineering"
        case .hiking: return "Hiking"
        case .camping: return "Camping"
        case .archery: return "Archery"
        case .shooting: return "Shooting"
        case .orienteering: return "Orienteering"
        case .paintball: return "Paintball"
        case .airsoft: return "Airsoft"
        case .obstacle_racing: return "Obstacle Course Racing"
        
        // Water
        case .swimming: return "Swimming"
        case .diving: return "Diving"
        case .surfing: return "Surfing"
        case .windsurfing: return "Windsurfing"
        case .kitesurfing: return "Kitesurfing"
        case .sailing: return "Sailing"
        case .rowing: return "Rowing"
        case .canoeing: return "Canoeing"
        case .kayaking: return "Kayaking"
        case .jet_skiing: return "Jet Skiing"
        case .water_skiing: return "Water Skiing"
        case .wakeboarding: return "Wakeboarding"
        case .snorkeling: return "Snorkeling"
        case .scuba_diving: return "Scuba Diving"
        case .fishing: return "Fishing"
        
        // Winter
        case .skiing: return "Skiing"
        case .snowboarding: return "Snowboarding"
        case .ice_skating: return "Ice Skating"
        case .figure_skating: return "Figure Skating"
        case .curling: return "Curling"
        case .bobsleigh: return "Bobsleigh"
        case .luge: return "Luge"
        case .skeleton: return "Skeleton"
        
        // Motors & Extreme
        case .cycling: return "Cycling"
        case .mountain_biking: return "Mountain Biking"
        case .bmx: return "BMX"
        case .skateboarding: return "Skateboarding"
        case .roller_skating: return "Roller Skating"
        case .motocross: return "Motocross"
        case .formula1: return "Formula 1"
        case .kart_racing: return "Kart Racing"
        case .drifting: return "Drifting"
        
        // Target
        case .darts: return "Darts"
        case .snooker: return "Snooker / Pool"
        case .cornhole: return "Cornhole"
        case .horseshoes: return "Horseshoes"
        case .lawn_bowls: return "Lawn Bowls"
        case .petanque: return "Petanque"
        
        // Mind
        case .chess: return "Chess"
        case .esports: return "Esports"
        case .bridge: return "Bridge"
        case .poker: return "Poker"
        case .go_game: return "Go"
        case .mahjong: return "Mahjong"
        
        // Other
        case .ultimate_frisbee: return "Ultimate Frisbee"
        case .disc_golf: return "Disc Golf"
        case .teqball: return "Teqball"
        case .footvolley: return "Footvolley"
        case .bossaball: return "Bossaball"
        case .parkour: return "Parkour"
        case .freerunning: return "Freerunning"
        case .slacklining: return "Slacklining"
        case .drone_racing: return "Drone Racing"
        case .quidditch: return "Quidditch"
        case .arm_wrestling: return "Arm Wrestling"
        }
    }
}

