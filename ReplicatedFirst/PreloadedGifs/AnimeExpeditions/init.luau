local module = {}

module.Optimized = {
    FPS = 1 / 15,
    Frames = {},
    ImageSwapAllowed = true,
    FrameStride = 5
}
module.OptimizedLooped = {
    FPS = 1 / 15,
    Frames = {},
    ImageSwapAllowed = true,
    FrameStride = 5
}

module.Detailed = {
    FPS = 1 / 30,
    Frames = {}
}
module.DetailedLooped = {
    FPS = 1 / 25,
    Frames = {}
}

module.AllFrames = {
    "rbxassetid://129293772017712",
    "rbxassetid://73872554063815",
    "rbxassetid://112755910441264",
    "rbxassetid://94743043388076",
    "rbxassetid://90643940248855",
    "rbxassetid://116767099652805",
    "rbxassetid://130404452537316",
    "rbxassetid://99080264352372",
    "rbxassetid://122653626308448",
    "rbxassetid://83456695737321",
    "rbxassetid://90657107053473",
    "rbxassetid://74486415017497",
    "rbxassetid://140543189391963",
    "rbxassetid://90172779701478",
    "rbxassetid://95521596236480",
    "rbxassetid://81942410497344",
    "rbxassetid://91580857015652",
    "rbxassetid://108604136313942",
    "rbxassetid://93202248032515",
    "rbxassetid://78884557104161",
    "rbxassetid://117876918711960",
    "rbxassetid://85976657808733",
    "rbxassetid://117844638787377",
    "rbxassetid://89261192987427",
    "rbxassetid://102781846677806",
    "rbxassetid://98871744752684",
    "rbxassetid://88676836939743",
    "rbxassetid://110244319183631",
    "rbxassetid://132088959655954",
    "rbxassetid://91356682008737",
    "rbxassetid://123678616918958",
    "rbxassetid://83037664347074",
    "rbxassetid://122199934600517",
    "rbxassetid://73545203253969",
    "rbxassetid://119558822305718",
    "rbxassetid://88954265576245",
    "rbxassetid://137826001718824",
    "rbxassetid://129498730764399",
    "rbxassetid://117194479689377",
    "rbxassetid://80495035466655",
    "rbxassetid://78455331516827",
    "rbxassetid://140650525509965",
    "rbxassetid://138399994552953",
    "rbxassetid://123718035100770",
    "rbxassetid://108793393783103",
    "rbxassetid://88316180896630",
    "rbxassetid://121467445556705",
    "rbxassetid://71009384018381",
    "rbxassetid://129002105816795",
    "rbxassetid://134406499003227",
    "rbxassetid://75194164501921",
    "rbxassetid://99195078298747",
    "rbxassetid://76727973196904",
    "rbxassetid://78477806056252",
    "rbxassetid://88865228143468",
    "rbxassetid://104485071247683",
    "rbxassetid://130264241429426",
    "rbxassetid://112337608313130",
    "rbxassetid://103156661680293",
    "rbxassetid://93255666774347",
    "rbxassetid://87669110184020",
    "rbxassetid://140416180336907",
    "rbxassetid://105830580243849",
    "rbxassetid://104139634400792",
    "rbxassetid://135539037936965",
    "rbxassetid://101868591921599",
    "rbxassetid://134581075805416",
    "rbxassetid://120675114955269",
    "rbxassetid://117522059486082",
    "rbxassetid://113933805980285",
    "rbxassetid://108466741010440",
    "rbxassetid://76523127952866",
    "rbxassetid://107032186656786",
    "rbxassetid://123457158867953",
    "rbxassetid://94497840795962",
    "rbxassetid://108988851352758",
    "rbxassetid://115529901008482",
    "rbxassetid://86911443162292",
    "rbxassetid://118318049014104",
    "rbxassetid://120423629253467",
    "rbxassetid://76425426145810",
    "rbxassetid://75784262323930",
    "rbxassetid://107540416960414",
    "rbxassetid://76783927605852",
    "rbxassetid://79076664017366",
    "rbxassetid://116183350642218",
    "rbxassetid://82101329528393",
    "rbxassetid://117612744051893",
    "rbxassetid://117497590077027",
    "rbxassetid://81525359088231",
    "rbxassetid://131531474517151",
    "rbxassetid://125243528139951",
    "rbxassetid://74728770634932",
    "rbxassetid://75096205473750",
    "rbxassetid://92303381444569",
    "rbxassetid://125991969314246",
    "rbxassetid://94451090371938",
    "rbxassetid://135586657633953",
    "rbxassetid://123557346656908",
    "rbxassetid://95552844952702",
    "rbxassetid://78773687036184",
    "rbxassetid://119991350640944",
    "rbxassetid://131356019711440",
    "rbxassetid://78981519018851",
    "rbxassetid://97591167950526",
    "rbxassetid://94469400345415",
    "rbxassetid://90181928524193",
    "rbxassetid://126703022190302",
    "rbxassetid://74543214288055",
    "rbxassetid://89245977495389",
    "rbxassetid://114957168702678",
    "rbxassetid://94460975590073",
    "rbxassetid://82707806646959",
    "rbxassetid://104150244854504",
    "rbxassetid://101475940596378",
    "rbxassetid://124645394224258",
    "rbxassetid://96002723937232",
    "rbxassetid://81318953746906",
    "rbxassetid://87813673352283",
    "rbxassetid://136572621394682",
    "rbxassetid://79046333552630",
    "rbxassetid://74452110626149",
    "rbxassetid://122542881505667",
    "rbxassetid://132532783114797",
    "rbxassetid://139522103423577",
    "rbxassetid://105818594405148",
    "rbxassetid://70563882009244",
    "rbxassetid://95379723650924",
    "rbxassetid://85556170848548",
    "rbxassetid://130641959886153",
    "rbxassetid://111791018097772",
    "rbxassetid://99753577213468",
    "rbxassetid://138156985778365",
    "rbxassetid://135134042116883",
    "rbxassetid://71494808398723",
    "rbxassetid://99233598707744",
    "rbxassetid://112057776864570",
    "rbxassetid://86580806935320",
    "rbxassetid://114834998164705",
    "rbxassetid://84621007042569",
    "rbxassetid://131272367062817",
    "rbxassetid://103770978897757",
    "rbxassetid://136327894633945",
    "rbxassetid://116228422217598",
    "rbxassetid://71436652442860",
    "rbxassetid://131719872810072",
    "rbxassetid://132245333186918",
    "rbxassetid://124537670346542",
    "rbxassetid://103286550347590",
    "rbxassetid://87946593549148"
}

for index, imageId in module.AllFrames do
    table.insert(module.Detailed.Frames, imageId)
    if index < 100 and index % module.Optimized.FrameStride == 0 then
        table.insert(module.Optimized.Frames, imageId)
    end
end

for i = 100, 150 do
    if i % module.OptimizedLooped.FrameStride == 0 then
        table.insert(module.OptimizedLooped.Frames, module.AllFrames[i])
    end
    table.insert(module.DetailedLooped.Frames, module.AllFrames[i])
end

for i = 150, 100, -1 do
    if i % module.OptimizedLooped.FrameStride == 0 then
        table.insert(module.OptimizedLooped.Frames, module.AllFrames[i])
    end
    table.insert(module.DetailedLooped.Frames, module.AllFrames[i])
end

return module
