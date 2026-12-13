module SyntaxLab.Workbench exposing (initial, analysed)

import Html.String as H exposing (Html)
import Html.String.Attributes as A
import Html.Htmx as Mx
import Json.Decode as D
import Json.Encode as E


type alias Request =
    { text : String, profile : String, configuration : String }


type alias Stage =
    { stage : String, status : String, elapsedUs : Int, detail : String, data : Maybe D.Value }


type alias Analysis =
    { request : Request, engine : String, release : String, sourceBaseline : String, maxSteps : Int, stageBudgetUs : Int, stages : List Stage }


f : String -> D.Decoder a -> D.Decoder a
f = D.field


requestDecoder : D.Decoder Request
requestDecoder =
    D.map3 Request (f "text" D.string) (f "profile" D.string) (f "configuration" D.string)


stageDecoder : D.Decoder Stage
stageDecoder =
    D.map5 Stage (f "stage" D.string) (f "status" D.string) (f "elapsedUs" D.int) (f "detail" D.string) (f "data" (D.nullable D.value))


analysisDecoder : D.Decoder Analysis
analysisDecoder =
    D.field "contract" D.string |> D.andThen (\version ->
        if version == "syntaxlab.workbench/1" then
            D.map7 Analysis requestDecoder (f "engine" D.string) (f "release" D.string) (f "sourceBaseline" D.string) (f "maxSteps" D.int) (f "stageBudgetUs" D.int) (f "stages" (D.list stageDecoder))
        else
            D.fail "Unsupported Workbench contract")


form : Request -> Html msg
form req =
    H.form (Mx.invokeWithSwap "#sl-response" "slAnalyse" [] [ A.class "sl-form", A.attribute "method" "post" ])
        [ H.node "label" [] [ H.text "Source text", H.textarea [ A.name "text", A.dir "auto", A.attribute "required" "", A.attribute "maxlength" "1000", A.attribute "rows" "5" ] [ H.text req.text ] ]
        , H.node "label" [] [ H.text "Language profile", H.select [ A.name "profile" ] (List.map (\(code,label) -> H.option [ A.value code, A.selected (code == req.profile) ] [ H.text label ]) [ ("en","English (experimental)"),("ar-MSA","Arabic (not implemented)"),("hi","Hindi (not implemented)"),("zh-Hans","Chinese (not implemented)") ]) ]
        , H.node "label" [] [ H.text "Tokenisation configuration", H.select [ A.name "configuration" ] (List.map (\(code,label) -> H.option [ A.value code, A.selected (code == req.configuration) ] [ H.text label ]) [ ("preserve-punctuation","Preserve punctuation (engine default)"),("omit-punctuation","Omit punctuation (explicit experiment)") ]) ]
        , H.button [ A.type_ "submit" ] [ H.text "Analyse with AI Syntax" ]
        ]


panel : String -> List (Html msg) -> Html msg
panel title children = H.section [ A.class "sl-panel" ] (H.h2 [] [ H.text title ] :: children)


intro : Request -> Html msg
intro req = panel "Linguistic Workbench"
    [ H.p [] [ H.text "Inspect the actual AI Syntax pipeline. Parsing is bounded to one nonempty English sentence, at most 40 tokens. Multiple sentences can be tokenised but will not be parsed in this increment." ]
    , H.p [] [ H.text "The results are exploratory and transient; they do not modify a corpus, create gold references or qualify a language. The existing bootstrap corpus assessments remain separate." ]
    , form req
    ]


initial : List (Html msg)
initial = [ intro (Request "John saw Mary" "en" "preserve-punctuation") ]


textCell : String -> Html msg
textCell val = H.node "td" [] [ H.text val ]


table : List String -> List (List String) -> Html msg
table headers rows = H.div [ A.class "sl-table-scroll" ]
    [ H.node "table" []
        [ H.node "thead" [] [ H.node "tr" [] (List.map (\v -> H.node "th" [ A.attribute "scope" "col" ] [ H.text v ]) headers) ]
        , H.node "tbody" [] (List.map (\row -> H.node "tr" [] (List.map textCell row)) rows)
        ]
    ]


spanDecoder : D.Decoder String
spanDecoder = D.map4 (\a b c d -> String.fromInt a ++ "–" ++ String.fromInt b ++ " / " ++ String.fromInt c ++ "–" ++ String.fromInt d)
    (f "charStart" D.int) (f "charEnd" D.int) (f "tokStart" D.int) (f "tokEnd" D.int)


tokenDecoder : D.Decoder (List String)
tokenDecoder = D.map8 (\uid sid form0 source lemma pos span0 features -> [String.fromInt uid,String.fromInt sid,form0,source,lemma,pos,span0,features])
    (f "uid" D.int) (f "sentence" D.int) (f "form" D.string) (f "source" D.string) (f "lemma" D.string) (f "pos" D.string) (f "span" spanDecoder) (f "features" D.string)


segmentDecoder : D.Decoder (List String)
segmentDecoder = D.map3 (\a b txt -> [String.fromInt a,String.fromInt b,txt]) (f "charStart" D.int) (f "charEnd" D.int) (f "text" D.string)


lexDecoder : D.Decoder (List String)
lexDecoder = D.map6 (\cat ids span0 sources features weight -> [cat,String.join ", " (List.map String.fromInt ids),span0,String.join ", " sources,features,Maybe.withDefault "—" (Maybe.map String.fromFloat weight)])
    (f "category" D.string) (f "tokenIds" (D.list D.int)) (f "span" spanDecoder) (f "sources" (D.list D.string)) (f "features" D.string) (f "weight" (D.nullable D.float))


pre : String -> Html msg
pre val = H.node "pre" [ A.class "sl-diagnostic", A.dir "auto" ] [ H.text val ]


renderDecoded : D.Decoder a -> (a -> Html msg) -> D.Value -> Html msg
renderDecoded decoder render value =
    case D.decodeValue decoder value of
        Ok decoded -> render decoded
        Err err -> H.p [ A.attribute "role" "alert" ] [ H.text ("Invalid stage projection: " ++ D.errorToString err) ]


renderData : String -> D.Value -> Html msg
renderData stage value =
    case stage of
        "segmentation" -> renderDecoded (D.list segmentDecoder) (table ["Start","End","Source text"]) value
        "tokenisation" -> renderDecoded (D.list (D.list tokenDecoder)) (List.concat >> table ["Token","Sentence","Form","Original slice","Lemma","POS","Char / token span","Features"]) value
        "lexicalisation" -> renderDecoded (D.map3 (\count matches truncated -> {count=count,matches=matches,truncated=truncated}) (f "count" D.int) (f "matches" (D.list lexDecoder)) (f "truncated" D.bool))
            (\p -> H.div [] [H.p [] [H.text (String.fromInt p.count ++ " candidates" ++ (if p.truncated then " · first 200 displayed" else ""))],table ["Category","Token IDs","Span","Sources","Features","Weight"] p.matches]) value
        "raw-tree" -> treeData value
        "normalisation" -> treeData value
        _ -> pre (E.encode 2 value)


treeData : D.Value -> Html msg
treeData = renderDecoded (D.map2 Tuple.pair (f "text" D.string) (f "truncated" D.bool))
    (\(txt,truncated) -> H.div [] [pre txt, H.p [] [H.text (if truncated then "Tree display truncated at 20,000 characters." else "Selected derivation; this is not a ranked or exhaustive ambiguity assessment.")]])


stageView : Stage -> Html msg
stageView st = H.node "details" [ A.class "sl-row", A.attribute "open" "" ]
    ([ H.node "summary" [] [ H.text (st.stage ++ " · " ++ st.status ++ " · " ++ String.fromInt st.elapsedUs ++ " µs") ] ]
        ++ (if String.isEmpty st.detail then [] else [ H.p [ A.dir "auto" ] [ H.text st.detail ] ])
        ++ (if st.stage == "raw-tree" then [ H.p [] [ H.text "Raw branch heads are placeholders until normalisation." ] ] else [])
        ++ (case st.data of
            Nothing -> []
            Just data0 -> [ renderData st.stage data0 ]))


analysed : D.Value -> Result D.Error (List (Html msg))
analysed raw = D.decodeValue analysisDecoder raw |> Result.map (\a ->
    [ intro a.request
    , panel "Experimental analysis"
        ([ H.p [] [ H.text (a.engine ++ " / " ++ a.release ++ " · " ++ a.request.profile ++ " · " ++ a.request.configuration) ]
         , H.p [] [ H.text ("Reference source: " ++ a.sourceBaseline ++ " · parser steps ≤ " ++ String.fromInt a.maxSteps ++ " · soft stage budget " ++ String.fromInt a.stageBudgetUs ++ " µs") ]
         , H.p [] [ H.text "Character intervals are half-open Unicode code-point offsets. Token intervals are sentence-local. Candidate lexical matches may include multiword matches not consumed by Earley." ]
         ] ++ List.map stageView a.stages)
    ])
