module SyntaxLab.Forest exposing (initial, result, history)

import Html.String as H exposing (Html)
import Html.String.Attributes as A
import Html.Htmx as Mx
import Json.Decode as D


type alias Summary =
    { uid : Int, mode : String, input : String, status : String, nodeCount : Maybe Int, choiceCount : Maybe Int, stop : Maybe String }


type alias Stats =
    { root : Maybe Int, leafCount : Maybe Int, altCount : Maybe Int, edgeCount : Maybe Int, hotspots : Maybe Int, duplicates : Maybe Int, shared : Maybe Int, occurrence : Maybe Int }


type alias Page =
    { offset : Int, altOffset : Int, sample : Int, sampleCount : Int, selectedAltCount : Int, work : Maybe Int, elapsedUs : Int, limit : Int }


type alias Node =
    { uid : Int, kind : String, category : String, start : Int, end : Int, altCount : Int }


type alias Selected =
    { uid : Int, category : String, kind : String, form : Maybe String, features : String, semantics : String, charStart : Int, charEnd : Int }


type alias Child =
    { index : Int, uid : Int, category : String }


type alias Alternative =
    { index : Int, uid : Int, head : Int, children : List Child }


type alias Choice =
    { node : Int, alt : Int }


type alias Detail =
    { nodes : List Node, selected : Maybe Selected, alts : List Alternative, tree : Maybe String, choices : List Choice, detail : String, baseline : String }


type alias Capture =
    { summary : Summary, stats : Stats, page : Page, detail : Detail }


f : String -> D.Decoder a -> D.Decoder a
f = D.field


mi : String -> D.Decoder (Maybe Int)
mi key = f key (D.nullable D.int)


summaryDecoder : D.Decoder Summary
summaryDecoder =
    D.map7 Summary (f "uid" D.int) (f "mode" D.string) (f "input" D.string) (f "status" D.string) (mi "nodeCount") (mi "choiceCount") (f "stop" (D.nullable D.string))


statsDecoder : D.Decoder Stats
statsDecoder =
    D.map8 Stats (mi "root") (mi "leafCount") (mi "altCount") (mi "edgeCount") (mi "hotspots") (mi "duplicates") (mi "shared") (mi "occurrence")


pageDecoder : D.Decoder Page
pageDecoder =
    D.map8 Page (f "offset" D.int) (f "altOffset" D.int) (f "sample" D.int) (f "sampleCount" D.int) (f "selectedAltCount" D.int) (mi "work") (f "elapsedUs" D.int) (f "limit" D.int)


nodeDecoder : D.Decoder Node
nodeDecoder =
    D.map6 Node (f "node_id" D.int) (f "kind" D.string) (f "category" D.string) (f "tok_start" D.int) (f "tok_end" D.int) (f "alt_count" D.int)


selectedDecoder : D.Decoder Selected
selectedDecoder =
    D.map8 Selected (f "node_id" D.int) (f "category" D.string) (f "kind" D.string) (f "form" (D.nullable D.string)) (f "features" D.string) (f "semantics" D.string) (f "char_start" D.int) (f "char_end" D.int)


altDecoder : D.Decoder Alternative
altDecoder =
    D.map4 Alternative (f "alt_ix" D.int) (f "alt_id" D.int) (f "head_ix" D.int) (f "children" (D.list (D.map3 Child (f "child_ix" D.int) (f "child_id" D.int) (f "category" D.string))))


detailDecoder : D.Decoder Detail
detailDecoder =
    D.map7 Detail (f "nodes" (D.list nodeDecoder)) (f "selected" (D.nullable selectedDecoder)) (f "alts" (D.list altDecoder)) (f "tree" (D.nullable D.string)) (f "choices" (D.list (D.map2 Choice (f "node_id" D.int) (f "alt_ix" D.int)))) (f "detail" D.string) (f "baseline" D.string)


captureDecoder : D.Decoder Capture
captureDecoder =
    D.map4 Capture summaryDecoder statsDecoder pageDecoder detailDecoder


panel : String -> List (Html msg) -> Html msg
panel title children = H.section [ A.class "sl-panel" ] (H.h2 [] [ H.text title ] :: children)


form : String -> List (Html msg) -> Html msg
form route children = H.form (Mx.invokeWithSwap "#sl-response" route [] [ A.class "sl-form", A.attribute "method" "post" ]) children


hidden : String -> String -> Html msg
hidden name value = H.input [ A.type_ "hidden", A.name name, A.value value ] []


button : String -> Html msg
button label = H.button [ A.type_ "submit" ] [ H.text label ]


requestForm : String -> String -> Int -> Html msg
requestForm mode txt cap =
    panel "Packed forest laboratory"
        [ H.p [] [ H.text "Capture an immutable graph, then inspect its ambiguity without rerunning the parser. Controlled fixtures isolate structure; English modes use the current default grammar and lexicon." ]
        , form "slForestCapture"
            [ H.node "label" [] [ H.text "Grammar / language", H.select [ A.name "mode" ] (List.map (\(code,label) -> H.option [ A.value code, A.selected (code == mode) ] [ H.text label ])
                [ ("catalan","Controlled: binary ambiguity"), ("binary","Controlled: exact recognition"), ("left","Controlled: left recursion"), ("right","Controlled: right recursion"), ("lexical","Controlled: lexical ambiguity"), ("unary","Controlled: unary chain"), ("late","Controlled: shared alternatives"), ("root-kind","Controlled: root kind"), ("english-preserve","English: preserve punctuation"), ("english-omit","English: omit punctuation") ]) ]
            , H.node "label" [] [ H.text "Source / symbols", H.textarea [ A.name "input", A.attribute "maxlength" "500", A.dir "auto" ] [ H.text txt ] ]
            , H.node "label" [] [ H.text "Choice count limit (1–4096)", H.input [ A.name "countLimit", A.type_ "number", A.value (String.fromInt cap), A.attribute "min" "1", A.attribute "max" "4096", A.attribute "required" "" ] [] ]
            , button "Capture forest"
            ]
        , form "slForestHistory" [ hidden "scope" "recent", button "Recent captures" ]
        ]


initial : List (Html msg)
initial = [ requestForm "catalan" "a a a a" 128 ]


readControl : Int -> Int -> Int -> Int -> Int -> String -> Html msg
readControl uid offset node altOffset sample label =
    form "slForestRead"
        (List.map (\(k,v) -> hidden k (String.fromInt v)) [ ("snapshotId",uid), ("offset",offset), ("nodeId",node), ("altOffset",altOffset), ("sample",sample) ] ++ [ button label ])


number : Maybe Int -> String
number = Maybe.map String.fromInt >> Maybe.withDefault "Not measured"


countLabel : Summary -> String
countLabel s =
    case (s.choiceCount,s.stop) of
        (Just n,Just "exhausted") -> String.fromInt n ++ " exact"
        (Just n,Just reason) -> "At least " ++ String.fromInt n ++ " (" ++ reason ++ ")"
        _ -> "Not measured"


metric : String -> String -> Html msg
metric label val = H.p [] [ H.text (label ++ ": " ++ val) ]


render : Capture -> List (Html msg)
render c =
    let
        s = c.summary
        p = c.page
        d = c.detail
        g = c.stats
        current = Maybe.map .uid d.selected |> Maybe.withDefault (-1)
        navigate offset node altOffset sample label = readControl s.uid offset node altOffset sample label
        nodeLink uid label = navigate p.offset uid 0 p.sample label
        occurrenceLabel = case g.occurrence of
            Just 1000001 -> "At least 1,000,001 (saturated)"
            _ -> number g.occurrence
        showAlt a = H.node "article" [ A.class "sl-row" ]
            [ H.h3 [] [ H.text ("Alternative " ++ String.fromInt a.index ++ " · identity " ++ String.fromInt a.uid) ]
            , H.p [] [ H.text ("Head child index: " ++ String.fromInt a.head) ]
            , H.div [ A.class "sl-controls" ] (List.map (\ch -> nodeLink ch.uid (String.fromInt ch.index ++ ": " ++ ch.category ++ " #" ++ String.fromInt ch.uid ++ (if ch.index == a.head then " (head)" else ""))) a.children)
            ]
        nodeRow n = H.node "article" [ A.class "sl-row" ]
            [ H.p [] [ H.text ("#" ++ String.fromInt n.uid ++ " · " ++ n.category ++ " · " ++ n.kind ++ " · tokens [" ++ String.fromInt n.start ++ ", " ++ String.fromInt n.end ++ ") · " ++ String.fromInt n.altCount ++ " alternatives") ], nodeLink n.uid "Inspect node" ]
        detailPanel = case d.selected of
            Nothing -> []
            Just n -> [ panel ("Node #" ++ String.fromInt n.uid ++ " · " ++ n.category)
                ([ H.p [] [ H.text (n.kind ++ " · characters [" ++ String.fromInt n.charStart ++ ", " ++ String.fromInt n.charEnd ++ ") · " ++ Maybe.withDefault "" n.form) ]
                 , H.node "details" [] [ H.node "summary" [] [ H.text "Feature / semantic diagnostics (display only)" ], H.node "pre" [ A.class "sl-diagnostic" ] [ H.text n.features ], H.node "pre" [ A.class "sl-diagnostic" ] [ H.text n.semantics ] ]
                 ] ++ List.map showAlt d.alts ++ (if p.altOffset > 0 then [ navigate p.offset current (max 0 (p.altOffset - 20)) p.sample "Previous alternatives" ] else []) ++ (if p.altOffset + 20 < p.selectedAltCount then [ navigate p.offset current (p.altOffset + 20) p.sample "More alternatives" ] else [])) ]
        samplesPanel = panel "Sampled globally consistent choices"
            ([ H.p [] [ H.text "At most 16 retained samples, in deterministic traversal order. Not ranked interpretations. The choice map is pinned to this capture." ], H.div [ A.class "sl-controls" ] (List.map (\i -> navigate p.offset current p.altOffset i ("Sample " ++ String.fromInt (i+1))) (List.range 0 (p.sampleCount - 1))) ]
             ++ (case d.tree of
                 Nothing -> []
                 Just tree -> [ H.h3 [] [ H.text ("Sample " ++ String.fromInt (p.sample + 1)) ], H.node "pre" [ A.class "sl-diagnostic" ] [ H.text tree ], H.node "details" [] [ H.node "summary" [] [ H.text "Pinned choice map" ], H.div [ A.class "sl-controls" ] (List.map (\ch -> nodeLink ch.node ("Node " ++ String.fromInt ch.node ++ " / alt " ++ String.fromInt ch.alt)) d.choices) ] ]))
    in
    [ requestForm s.mode s.input p.limit
    , panel ("Capture " ++ String.fromInt s.uid ++ " · " ++ s.status)
        [ H.p [] [ H.text d.detail ], metric "Consistent choices" (countLabel s), metric "Unfolded occurrences" occurrenceLabel
        , metric "Nodes / leaves" (number s.nodeCount ++ " / " ++ number g.leafCount), metric "Alternatives / child edges" (number g.altCount ++ " / " ++ number g.edgeCount)
        , metric "Ambiguous nodes / shared nodes" (number g.hotspots ++ " / " ++ number g.shared), metric "Structurally duplicate alternatives" (number g.duplicates)
        , metric "Choice traversal states" (number p.work), metric "Capture elapsed (µs)" (String.fromInt p.elapsedUs)
        , H.node "details" [] [ H.node "summary" [] [ H.text "Adapter reference" ], H.p [] [ H.text d.baseline ] ]
        ]
    ] ++ (if s.status /= "captured" then [] else
        [ panel "Forest nodes — ambiguity hotspots first"
            ([ navigate p.offset (-1) 0 p.sample "Synthetic root" ] ++ List.map nodeRow d.nodes ++ (if p.offset > 0 then [ navigate (max 0 (p.offset - 20)) current p.altOffset p.sample "Previous nodes" ] else []) ++ (if p.offset + 20 < Maybe.withDefault 0 s.nodeCount then [ navigate (p.offset + 20) current p.altOffset p.sample "More nodes" ] else []))
        ] ++ detailPanel ++ [ samplesPanel ])


result : D.Value -> Result D.Error (List (Html msg))
result raw = D.decodeValue captureDecoder raw |> Result.map render


history : D.Value -> Result D.Error (List (Html msg))
history raw = D.decodeValue (D.list summaryDecoder) raw |> Result.map (\rows -> initial ++ [ panel "Last 20 captures" (if List.isEmpty rows then [ H.p [] [ H.text "No captures yet." ] ] else List.map (\s -> H.node "article" [ A.class "sl-row" ] [ H.h3 [] [ H.text (String.fromInt s.uid ++ " · " ++ s.mode ++ " · " ++ s.status) ], H.p [ A.dir "auto" ] [ H.text s.input ], metric "Consistent choices" (countLabel s), readControl s.uid 0 (-1) 0 (-1) "Open capture" ]) rows) ])
