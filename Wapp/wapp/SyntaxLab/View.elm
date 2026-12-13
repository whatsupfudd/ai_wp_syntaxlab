module SyntaxLab.View exposing (Screen, welcome, problem, dashboard, receipt, started, cancelledP, runView, caseHistory, events, workbench, analysed, monitorView, monitorProblem, earley, earleyResult, earleyHistory, forest, forestResult, forestHistory)

import Html.String as H exposing (Html)
import Html.String.Attributes as A
import Html.Htmx as Mx
import Json.Decode as D
import SyntaxLab.Workbench as Wb
import SyntaxLab.Earley as Er
import SyntaxLab.Forest as Fo


type alias Screen msg = Html msg


form : String -> List (Html msg) -> Html msg
form route children =
    H.form (Mx.invokeWithSwap "#sl-response" route [] [ A.attribute "method" "post", A.class "sl-form" ]) children


hidden : String -> String -> Html msg
hidden key value = H.input [ A.type_ "hidden", A.name key, A.value value ] []


submit : String -> Html msg
submit label = H.button [ A.type_ "submit" ] [ H.text label ]


control : String -> String -> List ( String, String ) -> Html msg
control route label values = form route (List.map (\(k,v) -> hidden k v) values ++ [ submit label ])


browse : Int -> Int -> Int -> String -> Html msg
browse uid caseOffset runOffset label = control "slDashboard" label [ ("corpusId",String.fromInt uid),("caseOffset",String.fromInt caseOffset),("runOffset",String.fromInt runOffset) ]


frame : List (Html msg) -> Screen msg
frame children = H.div [ A.id "sl-workspace" ] [ H.node "header" [ A.class "sl-head" ] [ H.h1 [] [ H.text "SyntaxLab" ], H.p [] [ H.text "Linguistic research · assessment · qualification" ], browse 1 0 0 "Research overview", control "slWorkbench" "Linguistic Workbench" [], control "slEarley" "Earley laboratory" [], control "slForest" "Packed forest" [] ], H.node "main" [] children ]


welcome : Screen msg
welcome = frame [ H.h2 [] [ H.text "Research workbench" ], H.p [] [ H.text "Open the persistent catalogue to curate cases and launch bootstrap assessments." ], browse 1 0 0 "Open catalogue" ]


workbench : Screen msg
workbench = frame Wb.initial


analysed : D.Value -> Result D.Error (Screen msg)
analysed raw = Wb.analysed raw |> Result.map frame


earley : Screen msg
earley = frame Er.initial


earleyResult : D.Value -> Result D.Error (Screen msg)
earleyResult raw = Er.result raw |> Result.map frame


earleyHistory : D.Value -> Result D.Error (Screen msg)
earleyHistory raw = Er.history raw |> Result.map frame


forest : Screen msg
forest = frame Fo.initial


forestResult : D.Value -> Result D.Error (Screen msg)
forestResult raw = Fo.result raw |> Result.map frame


forestHistory : D.Value -> Result D.Error (Screen msg)
forestHistory raw = Fo.history raw |> Result.map frame


problem : String -> Screen msg
problem message = frame [ H.h2 [] [ H.text "Operation not completed" ], H.p [ A.attribute "role" "alert" ] [ H.text message ] ]


input : String -> String -> String -> Html msg
input label key val = H.node "label" [] [ H.text label, H.input [ A.name key, A.value val, A.attribute "required" "" ] [] ]


select : String -> String -> String -> List String -> Html msg
select label key selected options = H.node "label" [] [ H.text label, H.select [ A.name key ] (List.map (\v -> H.option [ A.value v, A.selected (v == selected) ] [ H.text v ]) options) ]


type alias Corpus = { uid : Int, code : String, label : String, revisionId : Maybe Int }
type alias Case = { uid : Int, code : String, revision : Int, profile : String, text : String, source : String, expectedCount : Int, status : String, provenance : String, partition : String, capability : String }
type alias Run = { uid : Int, status : String, total : Int, queued : Int, running : Int, completed : Int, failed : Int, cancelled : Int, passed : Int, mismatched : Int }
type alias Language = { code : String, label : String, status : String }
type alias Capability = { code : String, label : String }
type alias Revision = { uid : Int, revision : Int }
type alias Page = { corpusId : Int, caseOffset : Int, runOffset : Int, corpora : List Corpus, cases : List Case, runs : List Run, caseTotal : Int, runTotal : Int, languages : List Language, capabilities : List Capability, revisions : List Revision }


f : String -> D.Decoder a -> D.Decoder a
f = D.field


corpusDecoder : D.Decoder Corpus
corpusDecoder = D.map4 Corpus (f "uid" D.int) (f "code" D.string) (f "label" D.string) (f "revisionId" (D.nullable D.int))


caseDecoder : D.Decoder Case
caseDecoder = D.map2 (\build (prov,part,cap) -> build prov part cap)
    (D.map8 (\uid code rev profile txt source count status -> \prov part cap -> Case uid code rev profile txt source count status prov part cap)
        (f "uid" D.int) (f "code" D.string) (f "revision" D.int) (f "profile" D.string) (f "text" D.string) (f "source" D.string) (f "expectedCount" D.int) (f "status" D.string))
    (D.map3 (\a b c -> (a,b,c)) (f "provenance" D.string) (f "partition" D.string) (f "capability" D.string))


runDecoder : D.Decoder Run
runDecoder = D.map2 (\build (passed,mismatch) -> build passed mismatch)
    (D.map8 (\uid status total queued running completed failed cancelled -> \passed mismatch -> Run uid status total queued running completed failed cancelled passed mismatch)
        (f "uid" D.int) (f "status" D.string) (f "total" D.int) (f "queued" D.int) (f "running" D.int) (f "completed" D.int) (f "failed" D.int) (f "cancelled" D.int))
    (D.map2 Tuple.pair (f "passed" D.int) (f "mismatched" D.int))


pageDecoder : D.Decoder Page
pageDecoder = D.map2 (\build (langs,caps,revs) -> build langs caps revs)
    (D.map8 (\cid co ro corpora cases runs ct rt -> \langs caps revs -> Page cid co ro corpora cases runs ct rt langs caps revs)
        (f "corpusId" D.int) (f "caseOffset" D.int) (f "runOffset" D.int) (f "corpora" (D.list corpusDecoder)) (f "cases" (D.list caseDecoder)) (f "runs" (D.list runDecoder)) (f "caseTotal" D.int) (f "runTotal" D.int))
    (D.map3 (\a b c -> (a,b,c)) (f "languages" (D.list (D.map3 Language (f "code" D.string) (f "label" D.string) (f "status" D.string)))) (f "capabilities" (D.list (D.map2 Capability (f "code" D.string) (f "label" D.string)))) (f "revisions" (D.list (D.map2 Revision (f "uid" D.int) (f "revision" D.int)))))


caseForm : Int -> List String -> List String -> Case -> Html msg
caseForm cid profiles caps c =
    form "slSaveCase"
        [ hidden "corpusId" (String.fromInt cid), hidden "expectedRevision" (String.fromInt c.revision)
        , (if c.revision==0 then input "Case code" "code" c.code else hidden "code" c.code)
        , select "Language" "profile" c.profile profiles
        , H.node "label" [] [ H.text "Source text", H.textarea [ A.name "text", A.dir "auto", A.attribute "required" "" ] [ H.text c.text ] ]
        , input "Source reference" "source" c.source
        , H.node "label" [] [ H.text "Expected whitespace-unit count", H.input [ A.type_ "number", A.name "expectedCount", A.attribute "min" "0", A.value (String.fromInt c.expectedCount), A.attribute "required" "" ] [] ]
        , select "Reference status" "status" c.status [ "draft", "authored", "reviewed" ]
        , input "Annotation provenance" "provenance" c.provenance
        , select "Target capability (research tag)" "capability" c.capability caps
        , select "Partition" "partition" c.partition [ "development", "regression", "heldout" ]
        , submit (if c.revision == 0 then "Create case" else "Save new revision")
        ]


emptyCase : Case
emptyCase = Case 0 "" 0 "en" "" "manual entry" 0 "draft" "" "development" "BOOT-01"


runButton : Run -> Html msg
runButton r = H.node "article" [ A.class "sl-row" ]
    [ H.h3 [] [ H.text ("Run " ++ String.fromInt r.uid ++ " · " ++ r.status) ]
    , H.p [] [ H.text (String.fromInt (r.completed + r.failed + r.cancelled) ++ " / " ++ String.fromInt r.total ++ " settled · " ++ String.fromInt r.passed ++ " matched · " ++ String.fromInt r.mismatched ++ " mismatched") ]
    , control "slReadRun" "Inspect run" [ ("runId",String.fromInt r.uid),("offset","0") ] ]


panel : String -> List (Html msg) -> Html msg
panel title children = H.section [ A.class "sl-panel" ] (H.h2 [] [ H.text title ] :: children)


dashboard : D.Value -> Result D.Error (Screen msg)
dashboard raw = D.decodeValue (D.map2 dashboardView (f "dashboard" pageDecoder) (f "commandId" D.string)) raw


dashboardView : Page -> String -> Screen msg
dashboardView p commandId =
    let
        profiles = List.map .code p.languages
        selected = List.filter (\c -> c.uid == p.corpusId) p.corpora |> List.head
        launch = case selected |> Maybe.andThen .revisionId of
            Nothing -> H.p [] [ H.text "Publish a nonempty corpus first." ]
            Just rev -> form "slStartRun" [ hidden "commandId" commandId, select "Published revision ID" "revisionId" (String.fromInt rev) (List.map (String.fromInt << .uid) p.revisions), select "Partition" "partition" "all" ["all","development","regression","heldout"], submit "Start bootstrap assessment" ]
        caseRow c = H.node "details" [ A.class "sl-row" ] [ H.node "summary" [] [ H.text (c.code ++ " · revision " ++ String.fromInt c.revision ++ " · " ++ c.status), H.p [ A.dir "auto" ] [ H.text c.text ] ], caseForm p.corpusId profiles (List.map .code p.capabilities) c, control "slCaseHistory" "Revision history" [("caseId",String.fromInt c.uid),("offset","0")] ]
    in
    frame
        [ H.p [ A.class "sl-note" ] [ H.text "Bootstrap engine counts whitespace-separated units only. These results do not qualify AI Syntax or multilingual tokenisation." ]
        , panel "Corpora" (List.map (\c -> browse c.uid 0 p.runOffset (c.label ++ " · " ++ c.code)) p.corpora ++ [ form "slCreateCorpus" [input "Code" "code" "",input "Name" "label" "",submit "Create corpus"] ])
        , panel "Cases" ([ H.p [] [ H.text ("Corpus " ++ String.fromInt p.corpusId ++ " · " ++ String.fromInt p.caseTotal ++ " cases") ] ] ++ List.map caseRow p.cases ++ [ H.div [A.class "sl-controls"] ([ browse p.corpusId (max 0 (p.caseOffset-10)) p.runOffset "Previous cases" ] ++ (if p.caseOffset+10 < p.caseTotal then [browse p.corpusId (p.caseOffset+10) p.runOffset "More cases"] else [])), H.node "details" [] [ H.node "summary" [] [H.text "Add case"], caseForm p.corpusId profiles (List.map .code p.capabilities) emptyCase ], control "slPublish" "Publish immutable corpus revision" [("corpusId",String.fromInt p.corpusId)], launch ])
        , panel "Recent runs" (List.map runButton p.runs ++ [ browse p.corpusId p.caseOffset (max 0 (p.runOffset-10)) "Previous runs" ] ++ (if p.runOffset+10<p.runTotal then [browse p.corpusId p.caseOffset (p.runOffset+10) "Older runs"] else []))
        , panel "Languages" (List.map (\l -> H.p [] [H.text (l.label ++ " · " ++ l.status)]) p.languages)
        , panel "Capability catalogue" (List.map (\c -> H.p [] [H.text (c.code ++ " · " ++ c.label)]) p.capabilities)
        ]


receipt : String -> Bool -> D.Value -> Result D.Error (Screen msg)
receipt label isCorpus raw = D.decodeValue (D.map2 Tuple.pair (f "uid" D.int) (D.maybe (f "corpusId" D.int))) raw |> Result.map (\(uid,cid) -> frame [ panel label [H.p [] [H.text ("Recorded identity: " ++ String.fromInt uid)], browse (if isCorpus then uid else Maybe.withDefault 1 cid) 0 0 "Return to catalogue"] ])


started : D.Value -> Result D.Error (Screen msg)
started raw = D.decodeValue (f "uid" D.int) raw |> Result.map (\uid -> frame [ panel "Run request accepted" [control "slReadRun" "Inspect run" [("runId",String.fromInt uid),("offset","0")]] ])


type alias CaseResult = { code : String, text : String, state : String, expected : Int, observed : Maybe Int, passed : Maybe Bool, detail : Maybe String }


resultDecoder : D.Decoder CaseResult
resultDecoder = D.map7 CaseResult (f "code" D.string) (f "text" D.string) (f "state" D.string) (f "expected" D.int) (f "observed" (D.nullable D.int)) (f "passed" (D.nullable D.bool)) (f "detail" (D.nullable D.string))


runView : D.Value -> Result D.Error (Screen msg)
runView raw = D.decodeValue (D.map3 renderRun (f "run" runDecoder) (f "offset" D.int) (f "results" (D.list resultDecoder))) raw


renderRun : Run -> Int -> List CaseResult -> Screen msg
renderRun r offset results =
    let
        active = r.queued+r.running > 0
        args = [("runId",String.fromInt r.uid),("offset",String.fromInt offset)]
        item c = H.node "article" [A.class "sl-row"] [H.h3 [] [H.text (c.code ++ " · " ++ c.state)],H.p [A.dir "auto"] [H.text c.text],H.p [] [H.text ("Expected " ++ String.fromInt c.expected ++ " · observed " ++ (Maybe.map String.fromInt c.observed |> Maybe.withDefault "—") ++ (case c.passed of
            Just True -> " · matched"
            Just False -> " · mismatch"
            Nothing -> "") )],H.p [] [H.text (Maybe.withDefault "" c.detail)]]
    in
    frame [panel ("Run " ++ String.fromInt r.uid ++ " · " ++ r.status) ([H.div [A.id (monitorId r.uid)] [monitorBody r],control "slReadRun" "Refresh results" args,control "slEvents" "Event history" [("runId",String.fromInt r.uid),("after","0")]] ++ (if active then [control "slCancel" "Cancel outstanding jobs" [("runId",String.fromInt r.uid)]] else [])),panel "Case results" (List.map item results ++ [control "slReadRun" "Previous results" [("runId",String.fromInt r.uid),("offset",String.fromInt (max 0 (offset-20)))]] ++ (if offset+20<r.total then [control "slReadRun" "More results" [("runId",String.fromInt r.uid),("offset",String.fromInt (offset+20))]] else []))]


-- Monitor replies are children of the host-generated target wrapper. They
-- must NOT return a second element carrying that target's ID.
monitorId : Int -> String
monitorId uid = "sl-run-monitor-" ++ String.fromInt uid


monitorBody : Run -> Html msg
monitorBody r =
    H.div [ A.class "sl-monitor" ]
        ([ H.p [] [ H.text (r.status ++ " · Total " ++ String.fromInt r.total ++ " · completed " ++ String.fromInt r.completed ++ " · failed " ++ String.fromInt r.failed ++ " · cancelled " ++ String.fromInt r.cancelled) ]
         , H.node "progress" [ A.attribute "max" (String.fromInt r.total), A.value (String.fromInt (r.completed+r.failed+r.cancelled)) ] []
         , H.p [] [ H.text ("Matched " ++ String.fromInt r.passed ++ " · mismatched " ++ String.fromInt r.mismatched) ]
         ] ++ (if r.queued+r.running > 0 then
            [ H.form (Mx.invokeTriggeredSwap (Just ("#" ++ monitorId r.uid)) "slPollRun" "load delay:2500ms" [ Mx.OuterHTML ] [] [ A.attribute "method" "post" ])
                [ hidden "runId" (String.fromInt r.uid), hidden "offset" "0" ] ]
           else [ H.p [] [ H.text "Run settled. Refresh results to inspect the final case observations." ] ]))


monitorView : D.Value -> Result D.Error (Screen msg)
monitorView raw = D.decodeValue (f "run" runDecoder) raw |> Result.map monitorBody


monitorProblem : String -> Screen msg
monitorProblem msg = H.p [ A.attribute "role" "alert" ] [ H.text ("Monitoring interrupted: " ++ msg ++ ". Use Refresh results to resume.") ]


type alias History = { revision : Int, profile : String, text : String, source : String, expectedCount : Int, status : String, provenance : String, capability : String }


historyDecoder : D.Decoder History
historyDecoder = D.map8 History (f "revision" D.int) (f "profile" D.string) (f "text" D.string) (f "source" D.string) (f "expectedCount" D.int) (f "status" D.string) (f "provenance" D.string) (f "capability" D.string)


caseHistory : D.Value -> Result D.Error (Screen msg)
caseHistory raw = D.decodeValue (D.map5 renderHistory (f "uid" D.int) (f "code" D.string) (f "offset" D.int) (f "total" D.int) (f "revisions" (D.list historyDecoder))) raw


renderHistory : Int -> String -> Int -> Int -> List History -> Screen msg
renderHistory uid code offset total revisions =
    frame [panel (code ++ " · reference history") (List.map (\h -> H.node "article" [A.class "sl-row"] [H.h3 [] [H.text ("Revision " ++ String.fromInt h.revision ++ " · " ++ h.status)],H.p [A.dir "auto"] [H.text h.text],H.p [] [H.text (h.profile ++ " · " ++ h.capability ++ " · expected count " ++ String.fromInt h.expectedCount)],H.p [] [H.text (h.source ++ " — " ++ h.provenance)]]) revisions ++ [control "slCaseHistory" "Previous revisions" [("caseId",String.fromInt uid),("offset",String.fromInt (max 0 (offset-20)))]] ++ (if offset+20<total then [control "slCaseHistory" "Older revisions" [("caseId",String.fromInt uid),("offset",String.fromInt (offset+20))]] else []))]


type alias Event = { uid : Int, runId : Int, kind : String, at : String }


events : D.Value -> Result D.Error (Screen msg)
events raw = D.decodeValue (D.list (D.map4 Event (f "uid" D.int) (f "run_fk" D.int) (f "kind" D.string) (f "created_at" D.string))) raw |> Result.map (\es -> frame [panel "Run event history" (List.map (\e -> H.p [] [H.text (String.fromInt e.uid ++ " · " ++ e.kind ++ " · " ++ e.at)]) es ++ (case List.reverse es |> List.head of
    Nothing -> [H.p [] [H.text "No more events."]]
    Just e -> [control "slEvents" "Next events" [("runId",String.fromInt e.runId),("after",String.fromInt e.uid)],control "slReadRun" "Return to run" [("runId",String.fromInt e.runId),("offset","0")]]))])


cancelledP : D.Value -> Result D.Error (Screen msg)
cancelledP raw = D.decodeValue (f "uid" D.int) raw |> Result.map (\uid -> frame [panel "Cancellation request recorded" [control "slReadRun" "Inspect actual run state" [("runId",String.fromInt uid),("offset","0")]]])
