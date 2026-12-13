module BuildPage exposing (main)

import AppDef exposing (AppDef, defaultApp)
import Dict as D
import Html.StaticRender exposing (FunctionDef(..), run)
import Html.String as H exposing (Html)
import Html.String.Attributes as A
import Options exposing (RenderOptions)
import RootLayout as Root
import SyntaxLab.MainFrame as Frame
import SyntaxLab.View as V


appDefinition : RenderOptions -> AppDef
appDefinition options =
    let
        base = defaultApp "SyntaxLab"
    in
    { base | description = "Linguistic research and assessment", css = [ options.appRoot ++ "/css/syntaxlab.css" ], isActive = True, bodyClass = Just "syntaxlab-wapp", imports = [] }


syntaxlabPage : RenderOptions -> Html msg
syntaxlabPage options =
    Root.default options (Frame.default options ([ H.div [ A.id "sl-response" ] [ V.welcome ] ], [], appDefinition options))


main =
    run <| D.fromList [ ( "syntaxlab", FullPage syntaxlabPage ) ]
