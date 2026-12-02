#!/usr/bin/env python3
"""Writes the small UI-test project that drives the installed app: <work>/proj/Shots.xcodeproj.

It has one UI-testing target and no app of its own: Shots.swift launches Mo by its bundle id.
Usage: python3 make_project.py <work-dir>
"""
import shutil
import sys
from pathlib import Path

work = Path(sys.argv[1]) / "proj"
(work / "Shots.xcodeproj" / "xcshareddata" / "xcschemes").mkdir(parents=True, exist_ok=True)
shutil.copy(Path(__file__).with_name("Shots.swift"), work / "Shots.swift")
names = "build fileSrc fileProd fw group prods target srcPhase resPhase cfgTarget cfgProj projObj cfgT1 cfgT2 cfgP1 cfgP2".split()
i = {k: f"A1B2C3D4E5F6A7B8C9D0{n:04X}" for n, k in enumerate(names, 1)}
settings = ('CODE_SIGN_STYLE = Automatic; CODE_SIGNING_ALLOWED = NO; CODE_SIGNING_REQUIRED = NO; GENERATE_INFOPLIST_FILE = YES; '
            'IPHONEOS_DEPLOYMENT_TARGET = 17.0; PRODUCT_BUNDLE_IDENTIFIER = local.shots.uitests; PRODUCT_NAME = "$(TARGET_NAME)"; '
            'SDKROOT = iphoneos; SWIFT_VERSION = 5.0; TARGETED_DEVICE_FAMILY = "1,2";')
pbx = f'''// !$*UTF8*$!
{{
	archiveVersion = 1;
	classes = {{
	}};
	objectVersion = 56;
	objects = {{
		{i["build"]} /* Shots.swift in Sources */ = {{isa = PBXBuildFile; fileRef = {i["fileSrc"]}; }};
		{i["fileSrc"]} /* Shots.swift */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = Shots.swift; sourceTree = "<group>"; }};
		{i["fileProd"]} /* ShotsUITests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = ShotsUITests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};
		{i["fw"]} /* Frameworks */ = {{isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};
		{i["group"]} = {{isa = PBXGroup; children = ({i["fileSrc"]}, {i["prods"]}); sourceTree = "<group>"; }};
		{i["prods"]} /* Products */ = {{isa = PBXGroup; children = ({i["fileProd"]}); name = Products; sourceTree = "<group>"; }};
		{i["target"]} /* ShotsUITests */ = {{isa = PBXNativeTarget; buildConfigurationList = {i["cfgTarget"]}; buildPhases = ({i["srcPhase"]}, {i["fw"]}, {i["resPhase"]}); buildRules = (); dependencies = (); name = ShotsUITests; productName = ShotsUITests; productReference = {i["fileProd"]}; productType = "com.apple.product-type.bundle.ui-testing"; }};
		{i["projObj"]} /* Project object */ = {{isa = PBXProject; attributes = {{BuildIndependentTargetsInParallel = 1; LastUpgradeCheck = 1500; TargetAttributes = {{{i["target"]} = {{CreatedOnToolsVersion = 15.0;}};}};}}; buildConfigurationList = {i["cfgProj"]}; compatibilityVersion = "Xcode 14.0"; developmentRegion = en; hasScannedForEncodings = 0; knownRegions = (en, Base); mainGroup = {i["group"]}; productRefGroup = {i["prods"]}; projectDirPath = ""; projectRoot = ""; targets = ({i["target"]}); }};
		{i["resPhase"]} /* Resources */ = {{isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; }};
		{i["srcPhase"]} /* Sources */ = {{isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({i["build"]}); runOnlyForDeploymentPostprocessing = 0; }};
		{i["cfgT1"]} /* Debug */ = {{isa = XCBuildConfiguration; buildSettings = {{{settings} }}; name = Debug; }};
		{i["cfgT2"]} /* Release */ = {{isa = XCBuildConfiguration; buildSettings = {{{settings} }}; name = Release; }};
		{i["cfgP1"]} /* Debug */ = {{isa = XCBuildConfiguration; buildSettings = {{ALWAYS_SEARCH_USER_PATHS = NO; SDKROOT = iphoneos; }}; name = Debug; }};
		{i["cfgP2"]} /* Release */ = {{isa = XCBuildConfiguration; buildSettings = {{ALWAYS_SEARCH_USER_PATHS = NO; SDKROOT = iphoneos; }}; name = Release; }};
		{i["cfgTarget"]} = {{isa = XCConfigurationList; buildConfigurations = ({i["cfgT1"]}, {i["cfgT2"]}); defaultConfigurationIsVisible = 0; defaultConfigurationName = Debug; }};
		{i["cfgProj"]} = {{isa = XCConfigurationList; buildConfigurations = ({i["cfgP1"]}, {i["cfgP2"]}); defaultConfigurationIsVisible = 0; defaultConfigurationName = Debug; }};
	}};
	rootObject = {i["projObj"]};
}}
'''
(work / "Shots.xcodeproj" / "project.pbxproj").write_text(pbx)
ref = (f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{i["target"]}" BuildableName="ShotsUITests.xctest" '
       f'BlueprintName="ShotsUITests" ReferencedContainer="container:Shots.xcodeproj"></BuildableReference>')
(work / "Shots.xcodeproj" / "xcshareddata" / "xcschemes" / "Shots.xcscheme").write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1500" version="1.7">
   <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting="YES" buildForRunning="NO" buildForProfiling="NO" buildForArchiving="NO" buildForAnalyzing="NO">{ref}</BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES">
      <Testables><TestableReference skipped="NO">{ref}</TestableReference></Testables>
   </TestAction>
   <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" debugServiceExtension="internal" allowLocationSimulation="YES"></LaunchAction>
   <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" savedToolIdentifier="" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES"></ProfileAction>
   <AnalyzeAction buildConfiguration="Debug"></AnalyzeAction>
   <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"></ArchiveAction>
</Scheme>
''')
print("wrote", work / "Shots.xcodeproj")
