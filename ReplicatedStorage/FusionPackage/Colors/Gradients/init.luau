const Gradients: { [string]: ColorSequence } = {
    RockLee = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(190, 239, 153)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(116, 200, 102)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(42, 126, 63))
    }),
    Cthulhu = require(script.Cthulhu),
    SolidWhite = ColorSequence.new(Color3.new(1, 1, 1)),
    Black = ColorSequence.new(Color3.new()),

    White = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(153, 153, 153))
    }),

    Health = ColorSequence.new(Color3.fromRGB(90, 153, 27), Color3.fromRGB(150, 255, 46)),
    AbilityYellow = ColorSequence.new(Color3.fromRGB(255, 224, 51), Color3.fromRGB(255, 113, 26)),
    BrightYellow = ColorSequence.new(Color3.fromRGB(251, 255, 0), Color3.fromRGB(255, 94, 0)),
    Blue = ColorSequence.new(Color3.fromRGB(40, 194, 255), Color3.fromRGB(0, 101, 219)),
    BrightBlue = ColorSequence.new(Color3.fromRGB(28, 255, 255), Color3.fromRGB(0, 153, 255)),
    BrightPurple = ColorSequence.new(Color3.fromRGB(235, 83, 255), Color3.fromRGB(129, 19, 255)),
    BrightRed = ColorSequence.new(Color3.fromRGB(255, 47, 28), Color3.fromRGB(200, 0, 0)),
    BrightGreen = ColorSequence.new(Color3.fromRGB(214, 255, 30), Color3.fromRGB(76, 240, 0)),
    Green = ColorSequence.new(Color3.fromRGB(136, 255, 0), Color3.fromRGB(54, 180, 0)),
    Gold = ColorSequence.new(Color3.fromRGB(248, 255, 60), Color3.fromRGB(255, 107, 15)),
    Purple = ColorSequence.new(Color3.fromRGB(192, 65, 255), Color3.fromRGB(117, 68, 255)),
    DarkPurple = ColorSequence.new(Color3.fromRGB(66, 22, 88), Color3.fromRGB(28, 11, 44)),
    Yellow = ColorSequence.new(Color3.fromRGB(255, 216, 73), Color3.fromRGB(255, 175, 46)),
    LightGrey = ColorSequence.new(Color3.fromRGB(225, 225, 225), Color3.fromRGB(125, 125, 125)),
    Grey = ColorSequence.new(Color3.fromRGB(150, 150, 150), Color3.fromRGB(100, 100, 100)),
    DarkGrey = ColorSequence.new(Color3.fromRGB(50, 50, 50), Color3.fromRGB(80, 80, 80)),
    Cyan = ColorSequence.new(Color3.fromRGB(143, 255, 180), Color3.fromRGB(0, 186, 170)),
    Orange = ColorSequence.new(Color3.fromRGB(255, 163, 82), Color3.fromRGB(255, 122, 6)),
    Pink = ColorSequence.new(Color3.fromRGB(255, 180, 248), Color3.fromRGB(226, 75, 143)),

    Godlike = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(51, 194, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(95, 90, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(199, 81, 255))
    }),
    Gem = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 200, 255)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(189, 248, 254)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 0, 255))
    }),

    Normal = ColorSequence.new(Color3.fromRGB(175, 255, 126), Color3.fromRGB(121, 204, 70)),
    Hard = ColorSequence.new(Color3.fromRGB(255, 56, 30), Color3.fromRGB(184, 18, 0)),
    -- Nightmare = ColorSequence.new(Color3.fromRGB(192, 65, 255), Color3.fromRGB(117, 68,
    -- 255)),
    Nightmare = ColorSequence.new(Color3.fromRGB(255, 0, 208), Color3.fromRGB(65, 17, 255)),

    First = ColorSequence.new(Color3.fromRGB(255, 217, 15), Color3.fromRGB(255, 130, 15)),
    Second = ColorSequence.new(Color3.fromRGB(135, 205, 205), Color3.fromRGB(99, 141, 141)),
    Third = ColorSequence.new(Color3.fromRGB(226, 114, 80), Color3.fromRGB(166, 67, 38)),

    Red = ColorSequence.new(Color3.fromRGB(255, 51, 51), Color3.fromRGB(153, 27, 27)),
    Yen = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 234, 41)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 234, 41)),
        ColorSequenceKeypoint.new(0.7, Color3.fromRGB(255, 163, 26)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 163, 26))
    }),
    InsufficientCash = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 77, 77)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 77, 77)),
        ColorSequenceKeypoint.new(0.7, Color3.fromRGB(160, 48, 48)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 48, 48))
    }),

    Basic = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 149, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(25, 60, 235))
    }),
    Elite = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 203, 14)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(218, 118, 4))
    }),
    Boss = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 19, 19))
    }),

    Common = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(140, 154, 158)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(94, 95, 92))
    }),
    Rare = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 149, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(25, 60, 235))
    }),
    Epic = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(153, 10, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(76, 39, 154))
    }),
    Legendary = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 203, 14)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(218, 118, 4))
    }),
    Mythic = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 7, 7)),
        ColorSequenceKeypoint.new(0.2, Color3.fromRGB(247, 221, 27)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(93, 229, 30)),
        ColorSequenceKeypoint.new(0.6, Color3.fromRGB(43, 174, 194)),
        ColorSequenceKeypoint.new(0.8, Color3.fromRGB(97, 61, 206)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 84, 238))
    }),
    -- Mythic = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(171, 65,
    -- 206)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 84, 238)), }),
    Exotic = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 234, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(33, 240, 255)),
        ColorSequenceKeypoint.new(0.75, Color3.fromRGB(114, 231, 96)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 185, 37))
    }),
    Celestial = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 7, 7)),
        ColorSequenceKeypoint.new(0.25, Color3.fromRGB(247, 221, 27)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(93, 229, 30)),
        ColorSequenceKeypoint.new(0.75, Color3.fromRGB(43, 174, 194)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 84, 238))
    }),
    Secret = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 19, 19))
        -- ColorSequenceKeypoint.new(0.2, Color3.fromRGB(90, 19, 19)),
        -- ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 0, 0)),
        -- ColorSequenceKeypoint.new(0.8, Color3.fromRGB(90, 19, 19)),
        -- ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0))
    }),
    Exclusive = ColorSequence.new({
        -- pearl
        ColorSequenceKeypoint.new(0, Color3.fromRGB(183, 249, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(225, 178, 255))
    }),
    Godly = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 226, 60)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 251, 202)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(126, 255, 240))
    }),
    Unit = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(102, 102, 102))
    }),

    -- // Menu Gradients
    UnitInventory = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 247, 23)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(225, 106, 20))
    }),
    Shop = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(246, 184, 63)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(240, 76, 218)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(225, 39, 39))
    }),
    ItemInventory = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 217, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 106, 225))
    }),
    Areas = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(54, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(203, 225, 37))
    }),
    Summon = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(69, 249, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(78, 67, 225)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(252, 86, 255))
    }),
    TraitReroll = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(78, 67, 225)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(252, 86, 255))
    }),
    StatReroll = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(44, 192, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(154, 66, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(252, 86, 255))
    }),
    Play = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(69, 236, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(76, 225, 175))
    }),
    Quests = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 143, 0)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(225, 33, 33))
    }),
    Profile = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(56, 235, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(49, 76, 225))
    }),
    Calendar = ColorSequence.new(Color3.fromRGB(0, 101, 219), Color3.fromRGB(40, 194, 255)),
    Battlepass = ColorSequence.new(Color3.fromRGB(248, 255, 60), Color3.fromRGB(255, 107, 15)),
    Guild = ColorSequence.new(Color3.fromRGB(76, 240, 0), Color3.fromRGB(214, 255, 30)),
    Events = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 179, 56)),
        ColorSequenceKeypoint.new(0.75, Color3.fromRGB(255, 56, 59)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 56, 59))
    }),

    -- Expedition Buildings
    ExpeditionCenter = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 194)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 44))
    }),
    ExpeditionShop = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 188)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(246, 190, 50))
    }),
    ResearchLab = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(191, 248, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(54, 119, 255))
    }),
    ResourceDrill = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(197, 189, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(44, 78, 255))
    }),
    TrainingGrounds = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(182, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(49, 151, 255))
    }),
    GoldMine = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 124)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(227, 139, 0))
    }),
    Armory = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 124)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(193, 145, 0))
    }),
    QuestBoard = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(251, 245, 232)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 234, 49))
    }),

    Story = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 217, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 120, 255))
    }),
    Raid = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 51, 0)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(184, 0, 0))
    }),

    Burrowing = ColorSequence.new(Color3.fromRGB(233, 156, 101), Color3.fromRGB(114, 52, 7)),
    Zombify = ColorSequence.new(Color3.fromRGB(168, 227, 60), Color3.fromRGB(93, 125, 33)),
    Zombie = ColorSequence.new(Color3.fromRGB(164, 164, 164), Color3.fromRGB(62, 62, 62)),
    Zombified = ColorSequence.new(Color3.fromRGB(134, 163, 80), Color3.fromRGB(46, 57, 27)),
    Veil = ColorSequence.new(Color3.fromRGB(135, 118, 230), Color3.fromRGB(75, 66, 128)),

    Water = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(43, 204, 255)),
        ColorSequenceKeypoint.new(0.7, Color3.fromRGB(10, 101, 218)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 70, 207))
    }),
    Nature = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(159, 255, 36)),
        ColorSequenceKeypoint.new(0.7, Color3.fromRGB(41, 170, 9)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(3, 142, 0))
    }),
    FireGradient = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 161, 19)),
        ColorSequenceKeypoint.new(0.7, Color3.fromRGB(222, 94, 6)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(207, 62, 0))
    }),

    DamageStat = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 77, 77)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(194, 31, 31))
    }),
    SPAStat = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(76, 195, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(71, 111, 255))
    }),
    RangeStat = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 210, 76)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 175, 47))
    }),
    CritChanceStat = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 112, 29)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 165, 75))
    }),
    CritDamageStat = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(148, 16, 18)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(102, 0, 2))
    }),

    GuildCreate = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 234, 41)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 234, 41)),
        ColorSequenceKeypoint.new(0.7, Color3.fromRGB(255, 163, 26)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 163, 26))
    }),
    GuildJoin = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(184, 255, 41)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(184, 255, 41)),
        ColorSequenceKeypoint.new(0.7, Color3.fromRGB(75, 188, 19)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(75, 188, 19))
    }),
    GuildLeaderboards = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(41, 237, 255)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(41, 237, 255)),
        ColorSequenceKeypoint.new(0.7, Color3.fromRGB(26, 160, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(26, 160, 255))
    }),

    GeoBrown = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(232, 138, 87)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(126, 56, 19))
    }),
    WoodBrown = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(123, 73, 46)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(49, 29, 19))
    }),

    CutWhite = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(0.4, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(0.6, Color3.new(0.8, 0.8, 0.8)),
        ColorSequenceKeypoint.new(0.601, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(1, Color3.new(0.8, 0.8, 0.8))
    }),
    YutaMagenta = ColorSequence.new(Color3.fromRGB(216, 133, 215), Color3.fromRGB(136, 9, 15)),
    YutaMagentaWhite = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(177, 128, 157)),
        ColorSequenceKeypoint.new(0.3, Color3.fromRGB(250, 230, 250)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(250, 230, 250)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(178, 128, 158))
    }),

    ZerefBlack = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(35, 35, 35)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(35, 35, 35))
    }),

    StorySky = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(53, 161, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(20, 0, 81)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(35, 0, 150))
    }),
    RaidSky = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(116, 20, 20)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(29, 0, 0)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 0, 0))
    }),
    Rainbow = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromHex("#9DFF70")),
        ColorSequenceKeypoint.new(0.25, Color3.fromHex("#FFC045")),
        ColorSequenceKeypoint.new(0.5, Color3.fromHex("#FF7171")),
        ColorSequenceKeypoint.new(0.75, Color3.fromHex("#BE6CFF")),
        ColorSequenceKeypoint.new(1, Color3.fromHex("#67EDFF"))
    }),
    Blood = ColorSequence.new(Color3.fromRGB(20, 3, 2), Color3.fromRGB(66, 0, 0)),
    Crimson = ColorSequence.new(Color3.fromRGB(20, 3, 2), Color3.fromRGB(66, 0, 0)),

    -- Update 1.0
    Shenron = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 249, 76)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(172, 255, 120)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(128, 255, 250))
    }),
    DragonBackground = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(185, 185, 153)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(99, 104, 130)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(31, 33, 48))
    }),

    -- Item Gradients
    TraitRerollText = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(167, 211, 252)),
        ColorSequenceKeypoint.new(0.3, Color3.fromRGB(167, 211, 252)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(252, 153, 214)),
        ColorSequenceKeypoint.new(0.75, Color3.fromRGB(255, 68, 55)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 68, 55))
    }),
    StatRerollText = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(61, 156, 255)),
        ColorSequenceKeypoint.new(0.2, Color3.fromRGB(61, 156, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(172, 255, 255)),
        ColorSequenceKeypoint.new(0.8, Color3.fromRGB(179, 69, 247)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(179, 69, 247))
    }),
    GoldText = ColorSequence.new(Color3.fromRGB(248, 255, 60), Color3.fromRGB(255, 107, 15)),
    GemText = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(61, 156, 255)),
        ColorSequenceKeypoint.new(0.2, Color3.fromRGB(61, 156, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(172, 255, 255)),
        ColorSequenceKeypoint.new(0.8, Color3.fromRGB(179, 69, 247)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(179, 69, 247))
    }),
    YenText = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 234, 41)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 234, 41)),
        ColorSequenceKeypoint.new(0.7, Color3.fromRGB(255, 163, 26)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 163, 26))
    }),

    -- Elements
    Dark = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(154, 71, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(83, 0, 199))
    }),
    Farm = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 203, 14)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(218, 118, 4))
    }),
    Flame = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(253, 194, 0)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(253, 76, 0))
    }),
    Gale = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(204, 255, 108)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(66, 132, 0))
    }),
    Hydro = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(54, 218, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(54, 81, 255))
    }),
    Light = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 244, 125)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 174, 0))
    }),
    Neutral = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(176, 176, 176))
    }),
    Plasma = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(251, 210, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(76, 90, 255))
    }),
    Storm = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(125, 251, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 142, 130))
    }),
    Terra = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(232, 138, 87)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(126, 56, 19))
    }),

    -- Archetypes
    Magical = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(98, 255, 247)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 118, 253))
    }),
    Physical = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 42, 42)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(113, 0, 0))
    }),
    Psychic = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 215)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(233, 44, 214))
    }),

    SummerWhite = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(194, 229, 255)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(194, 229, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(92, 182, 249))
    }),
    SummerBlue = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(92, 255, 222)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 110, 255))
    }),
    SummerYellowBlue = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 28)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 195, 255))
    }),
    KitsuneRed = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 34, 93)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 34, 93)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(111, 0, 2))
    }),
    DaylightYellow = ColorSequence.new(Color3.fromRGB(255, 232, 140), Color3.fromRGB(255, 170, 32)),
    StormBlue = ColorSequence.new(Color3.fromRGB(55, 20, 116), Color3.fromRGB(38, 101, 218)),

    EclipseOrange = ColorSequence.new(Color3.fromRGB(255, 60, 0), Color3.fromRGB(255, 163, 0)),
    EclipseCorruption = ColorSequence.new(Color3.fromRGB(246, 6, 40), Color3.fromRGB(94, 0, 108)),
    EclipseDivinity = ColorSequence.new(Color3.fromRGB(249, 228, 102), Color3.fromRGB(250, 249, 248)),

    Kaiju = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 157, 255)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(0, 157, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(102, 0, 255))
    }),

    -- Halloween
    Halloween = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 160, 30)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 100, 10)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(115, 35, 215))
    }),
    HalloweenPumpkin = ColorSequence.new(Color3.fromRGB(255, 190, 60), Color3.fromRGB(230, 90, 0)),
    HalloweenWitch = ColorSequence.new(Color3.fromRGB(190, 110, 255), Color3.fromRGB(90, 30, 170)),
    HalloweenSlime = ColorSequence.new(Color3.fromRGB(205, 255, 90), Color3.fromRGB(70, 170, 30)),
    HalloweenNight = ColorSequence.new(Color3.fromRGB(70, 40, 100), Color3.fromRGB(20, 12, 30))
}

Gradients.Exalted = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Gradients.Secret.Keypoints[1].Value),
    ColorSequenceKeypoint.new(0.45, Gradients.Secret.Keypoints[#Gradients.Secret.Keypoints].Value),
    ColorSequenceKeypoint.new(0.78, Color3.fromRGB(135, 55, 205)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(179, 44, 130))
})

Gradients.Tournament = Gradients.Legendary
Gradients.Crafting = Gradients.BrightYellow
Gradients.Evolve = Gradients.BrightPurple
Gradients.Index = Gradients.BrightPurple
Gradients.LevelMilestones = Gradients.BrightYellow
Gradients.ShinyTransfer = Gradients.Exclusive
Gradients.UnitAscension = Gradients.BrightPurple
Gradients.PortalAugment = Gradients.TraitReroll
Gradients.Portal = Gradients.SummerWhite

Gradients.Fishing = Gradients.SummerBlue
Gradients.FishingRod = Gradients.SummerBlue

Gradients.BossRush = Gradients.EclipseCorruption
Gradients.FourthGate = Gradients.Cyan
Gradients.SoulFurnace = Gradients.FireGradient
Gradients.HalloweenTrick = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 170, 30)),
    ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 120, 10)),
    ColorSequenceKeypoint.new(0.65, Color3.fromRGB(185, 45, 185)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(125, 50, 245))
})

return Gradients
