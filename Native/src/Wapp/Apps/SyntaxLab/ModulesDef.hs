{-# LANGUAGE ForeignFunctionInterface,OverloadedStrings #-}
module Wapp.Apps.SyntaxLab.ModulesDef (exports,ew_plugin_init) where
import Data.Text (Text)
import qualified Native.Registry as Rg
import qualified Native.ABI as ABI
import Wapp.Apps.SyntaxLab.Ops
exports :: [(Text,[(Text,NativeLibFunction)])]
exports = [("syntaxlab.app",[("dashboard",operation Dashboard),("createCorpus",operation CreateCorpus),("saveCase",operation SaveCase),("publish",operation Publish),("startRun",operation StartRun),("readRun",operation ReadRun),("cancel",operation Cancel),("events",operation Events),("caseHistory",operation CaseHistory),("analyse",operation Analyse),("monitorRun",operation MonitorRun),("earleyProbe",operation EarleyProbe),("earleyHistory",operation EarleyHistory),("forestCapture",operation ForestCapture),("forestRead",operation ForestRead),("forestHistory",operation ForestHistory)])]
ew_plugin_init :: IO ()
ew_plugin_init = do
  _ <- Rg.registerExportsWithABI ABI.nativeABI exports
  pure ()
foreign export ccall "ew_plugin_init" ew_plugin_init :: IO ()
