module DynRoutes exposing (main)

import Dict as D
import FunctionRouter exposing (run)
import SyntaxLab.Actions as Actions


main =
    let
        specs = Actions.registrations
        functions = D.fromList (List.map (\( label, action, _ ) -> ( label, action )) specs)
        continuations = D.fromList (List.concatMap (\( label, _, handlers ) -> List.map (\( recipient, handler ) -> ( label ++ "." ++ recipient, handler )) handlers) specs)
    in
    run ( functions, continuations )
