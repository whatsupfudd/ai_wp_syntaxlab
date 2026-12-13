module SyntaxLab.Earley exposing (initial, result, history)

import Html.String as H exposing (Html)
import Html.String.Attributes as A
import Html.Htmx as Mx
import Json.Decode as D


type alias Probe =
    { uid : Int
    , fixture : String
    , input : String
    , stepLimit : Int
    , status : String
    , detail : String
    , baseline : String
    , metrics : Metrics
    }


type alias Metrics =
    { expected : Maybe Int
    , observed : Maybe Int
    , missing : Maybe Int
    , extra : Maybe Int
    , items : Maybe Int
    , nodes : Maybe Int
    , alternatives : Maybe Int
    , elapsedUs : Int
    }


probeDecoder : D.Decoder Probe
probeDecoder =
    D.map8 Probe
        (D.field "uid" D.int)
        (D.field "fixture" D.string)
        (D.field "input" D.string)
        (D.field "stepLimit" D.int)
        (D.field "status" D.string)
        (D.field "detail" D.string)
        (D.field "baseline" D.string)
        (D.map8 Metrics
            (D.field "expected" (D.nullable D.int))
            (D.field "observed" (D.nullable D.int))
            (D.field "missing" (D.nullable D.int))
            (D.field "extra" (D.nullable D.int))
            (D.field "items" (D.nullable D.int))
            (D.field "nodes" (D.nullable D.int))
            (D.field "alternatives" (D.nullable D.int))
            (D.field "elapsedUs" D.int)
        )


panel : String -> List (Html msg) -> Html msg
panel title children = H.section [ A.class "sl-panel" ] (H.h2 [] [ H.text title ] :: children)


form : String -> String -> Int -> Html msg
form fixture input steps =
    H.form (Mx.invokeWithSwap "#sl-response" "slEarleyProbe" [] [ A.class "sl-form", A.attribute "method" "post" ])
        [ H.node "label" []
            [ H.text "Controlled grammar"
            , H.select [ A.name "fixture" ]
                (List.map (\( code, label ) -> H.option [ A.value code, A.selected (code == fixture) ] [ H.text label ])
                    [ ( "binary", "S → N V" ), ( "left", "Left recursion" ), ( "right", "Right recursion" )
                    , ( "catalan", "Ambiguous binary branching" ), ( "lexical", "Lexical ambiguity" )
                    , ( "unary", "Unary chain and ternary rule" ), ( "late", "Shared constituents and alternatives" ), ( "root-kind", "Reject lexical-only start category" )
                    ])
            ]
        , H.node "label" [] [ H.text "Symbol sequence (a, b or x; up to 7)", H.input [ A.name "input", A.value input, A.attribute "maxlength" "64" ] [] ]
        , H.node "label" [] [ H.text "Agenda step limit", H.input [ A.name "stepLimit", A.type_ "number", A.value (String.fromInt steps), A.attribute "min" "1", A.attribute "max" "200000", A.attribute "required" "" ] [] ]
        , H.button [ A.type_ "submit" ] [ H.text "Compare with independent oracle" ]
        ]


historyForm : Html msg
historyForm =
    H.form (Mx.invokeWithSwap "#sl-response" "slEarleyHistory" [] [ A.class "sl-form", A.attribute "method" "post" ])
        [ H.input [ A.type_ "hidden", A.name "scope", A.value "recent" ] []
        , H.button [ A.type_ "submit" ] [ H.text "Recent experiments" ]
        ]


intro : String -> String -> Int -> Html msg
intro fixture input steps =
    panel "Earley algorithm laboratory"
        [ H.p [] [ H.text "Compare all canonical trees for a small controlled grammar. Symbols a and b have explicit lexical categories; x is unknown. The grammar and oracle are separate from English tokenisation and morphology." ]
        , H.p [] [ H.text "A matched negative result means that both implementations reject the sequence. A resource limit or exception is not a negative result. Experiments are recorded in PostgreSQL." ]
        , form fixture input steps
        , historyForm
        ]


initial : List (Html msg)
initial = [ intro "catalan" "a a a a" 200000 ]


number : Maybe Int -> String
number = Maybe.map String.fromInt >> Maybe.withDefault "Not measured"


metric : String -> Maybe Int -> Html msg
metric name value = H.p [] [ H.text (name ++ ": " ++ number value) ]


renderProbe : Probe -> Html msg
renderProbe p =
    H.node "article" [ A.class "sl-row" ]
        [ H.h3 [] [ H.text ("Experiment " ++ String.fromInt p.uid ++ " · " ++ p.fixture ++ " · " ++ p.status) ]
        , H.p [] [ H.text ("Input: " ++ (if String.isEmpty p.input then "(empty)" else p.input)) ]
        , metric "Oracle trees" p.metrics.expected
        , metric "Earley trees" p.metrics.observed
        , metric "Missing trees" p.metrics.missing
        , metric "Extra trees" p.metrics.extra
        , metric "Chart items" p.metrics.items
        , metric "Forest nodes" p.metrics.nodes
        , metric "Packed alternatives (including root)" p.metrics.alternatives
        , H.p [] [ H.text ("Agenda limit " ++ String.fromInt p.stepLimit ++ " · elapsed " ++ String.fromInt p.metrics.elapsedUs ++ " µs (including oracle and forcing)") ]
        , H.node "details" [] [ H.node "summary" [] [ H.text "Diagnostics and reference revision" ], H.p [] [ H.text p.detail ], H.p [] [ H.text p.baseline ] ]
        ]


result : D.Value -> Result D.Error (List (Html msg))
result raw = D.decodeValue probeDecoder raw |> Result.map (\p -> [ intro p.fixture p.input p.stepLimit, panel "Comparison" [ renderProbe p ] ])


history : D.Value -> Result D.Error (List (Html msg))
history raw = D.decodeValue (D.list probeDecoder) raw |> Result.map (\ps -> initial ++ [ panel "Last 20 experiments" (if List.isEmpty ps then [ H.p [] [ H.text "No experiments recorded." ] ] else List.map renderProbe ps) ])
