module SyntaxLab.Actions exposing (registrations)

import FunctionRouter as R
import Json.Decode as D
import Json.Encode as E
import SyntaxLab.View as V


type Field = TextField String | IntField String


fieldDecoder : Field -> D.Decoder ( String, E.Value )
fieldDecoder field =
    case field of
        TextField key -> D.map (\v -> ( key, E.string v )) (D.field key D.string)
        IntField key ->
            D.field key (D.oneOf [ D.int, D.string |> D.andThen (\s -> case String.toInt s of
                Just n -> D.succeed n
                Nothing -> D.fail "integer required") ])
                |> D.map (\v -> ( key, E.int v ))


paramsDecoder : List Field -> D.Decoder E.Value
paramsDecoder fields =
    List.foldr (\field rest -> D.map2 (::) (fieldDecoder field) rest) (D.succeed []) fields |> D.map E.object


invoke : String -> List Field -> R.DynInvokeFct msg
invoke action fields _ raw =
    case D.decodeValue (R.formParamsP (paramsDecoder fields)) raw of
        Err _ -> R.Forward [ V.problem "Invalid or missing form parameters." ]
        Ok params -> R.ExecNative { package = "syntaxlab.app", action = action, rcpt = "reply", params = params }


reply : (D.Value -> Result D.Error (V.Screen msg)) -> R.CompContinuation msg
reply decode = replyWith V.problem decode


replyWith : (String -> V.Screen msg) -> (D.Value -> Result D.Error (V.Screen msg)) -> R.CompContinuation msg
replyWith problem decode _ raw =
    case D.decodeValue (R.resultParser (D.field "ok" D.bool)) raw of
        Ok True ->
            case D.decodeValue (R.resultParser (D.field "data" D.value)) raw |> Result.andThen decode of
                Ok screen -> R.Forward [ screen ]
                Err err -> R.Forward [ problem (D.errorToString err) ]
        _ -> R.Forward [ problem (D.decodeValue (R.resultParser (D.field "code" D.string)) raw |> Result.withDefault "Service unavailable") ]


registration : String -> String -> List Field -> (D.Value -> Result D.Error (V.Screen msg)) -> ( String, R.DynInvokeFct msg, List ( String, R.CompContinuation msg ) )
registration route action fields decode =
    ( route, invoke action fields, [ ( "reply", reply decode ) ] )


registrations : List ( String, R.DynInvokeFct msg, List ( String, R.CompContinuation msg ) )
registrations =
    [ registration "slDashboard" "dashboard" [ IntField "corpusId", IntField "caseOffset", IntField "runOffset" ] V.dashboard
    , registration "slCreateCorpus" "createCorpus" [ TextField "code", TextField "label" ] (V.receipt "Corpus created" True)
    , registration "slSaveCase" "saveCase" [ IntField "corpusId", TextField "code", IntField "expectedRevision", TextField "profile", TextField "text", TextField "source", IntField "expectedCount", TextField "status", TextField "provenance", TextField "partition", TextField "capability" ] (V.receipt "Case revision saved" False)
    , registration "slPublish" "publish" [ IntField "corpusId" ] (V.receipt "Corpus revision published" False)
    , registration "slStartRun" "startRun" [ TextField "commandId", IntField "revisionId", TextField "partition" ] V.started
    , registration "slReadRun" "readRun" [ IntField "runId", IntField "offset" ] V.runView
    , registration "slCancel" "cancel" [ IntField "runId" ] V.cancelledP
    , registration "slCaseHistory" "caseHistory" [ IntField "caseId", IntField "offset" ] V.caseHistory
    , registration "slEvents" "events" [ IntField "runId", IntField "after" ] V.events
    , ( "slWorkbench", \_ _ -> R.Forward [ V.workbench ], [] )
    , ( "slEarley", \_ _ -> R.Forward [ V.earley ], [] )
    , registration "slEarleyProbe" "earleyProbe" [ TextField "fixture", TextField "input", IntField "stepLimit" ] V.earleyResult
    , registration "slEarleyHistory" "earleyHistory" [ TextField "scope" ] V.earleyHistory
    , ( "slForest", \_ _ -> R.Forward [ V.forest ], [] )
    , registration "slForestCapture" "forestCapture" [ TextField "mode", TextField "input", IntField "countLimit" ] V.forestResult
    , registration "slForestRead" "forestRead" [ IntField "snapshotId", IntField "offset", IntField "nodeId", IntField "altOffset", IntField "sample" ] V.forestResult
    , registration "slForestHistory" "forestHistory" [ TextField "scope" ] V.forestHistory
    , registration "slAnalyse" "analyse" [ TextField "text", TextField "profile", TextField "configuration" ] V.analysed
    , ( "slPollRun", invokePoll, [ ( "reply", replyWith V.monitorProblem V.monitorView ) ] )
    ]


invokePoll : R.DynInvokeFct msg
invokePoll _ raw =
    case D.decodeValue (R.formParamsP (paramsDecoder [ IntField "runId", IntField "offset" ])) raw of
        Err _ -> R.Forward [ V.monitorProblem "Invalid monitoring parameters" ]
        Ok params -> R.ExecNative { package = "syntaxlab.app", action = "monitorRun", rcpt = "reply", params = params }
