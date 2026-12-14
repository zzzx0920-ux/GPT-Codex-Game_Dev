"""Generate a dependency-free Xcode project; safe to rerun from any directory."""
import hashlib
import json
import plistlib
from pathlib import Path

root = Path(__file__).resolve().parents[1]
project = root/'BeuriFace.xcodeproj'
project.mkdir(exist_ok=True)
def ident(text): return hashlib.sha1(text.encode()).hexdigest()[:24].upper()
def q(text): return json.dumps(text)
objects = []
def obj(key, content):
    objects.append(f'{ident(key)} = {{ {content} }};')
    return ident(key)
sources = ['Core/LiveLinkPacket.swift', 'App/FaceSender.swift', 'App/FaceUSBSender.swift', 'App/FaceCapture.swift', 'App/BeuriFaceApp.swift']
source_ids, refs = [], []
for path in sources:
    ref = obj('ref:'+path, f'isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {q(path)}; sourceTree = "<group>";')
    refs.append(ref)
    source_ids.append(obj('build:'+path, f'isa = PBXBuildFile; fileRef = {ref};'))
refs.append(obj('info', 'isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = App/Info.plist; sourceTree = "<group>";'))
asset_ref = obj('assets', 'isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = App/Assets.xcassets; sourceTree = "<group>";')
refs.append(asset_ref)
asset_build = obj('build:assets', f'isa = PBXBuildFile; fileRef = {asset_ref};')
product = obj('product', 'isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = BeuriFace.app; sourceTree = BUILT_PRODUCTS_DIR;')
products = obj('products', f'isa = PBXGroup; children = ({product},); name = Products; sourceTree = "<group>";')
group = obj('main', f'isa = PBXGroup; children = ({",".join(refs+[products])},); sourceTree = "<group>";')
source_phase = obj('sources', f'isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = ({",".join(source_ids)},); runOnlyForDeploymentPostprocessing = 0;')
framework_phase = obj('frameworks', 'isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0;')
resource_phase = obj('resources', f'isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = ({asset_build},); runOnlyForDeploymentPostprocessing = 0;')
config_lists = {}
for scope in ['project','target']:
    configs = []
    for config in ['Debug','Release']:
        settings = {
            'CLANG_ENABLE_MODULES': 'YES', 'SDKROOT': 'iphoneos', 'IPHONEOS_DEPLOYMENT_TARGET': '16.0',
            'SWIFT_VERSION': '5.0', 'SWIFT_OPTIMIZATION_LEVEL': '-Onone' if config=='Debug' else '-O',
            'SWIFT_COMPILATION_MODE': 'singlefile' if config=='Debug' else 'wholemodule',
            'DEBUG_INFORMATION_FORMAT': 'dwarf' if config=='Debug' else 'dwarf-with-dsym',
        }
        if config=='Debug': settings['SWIFT_ACTIVE_COMPILATION_CONDITIONS']='DEBUG'
        if scope=='target': settings.update({
            'PRODUCT_NAME': 'BeuriFace', 'PRODUCT_BUNDLE_IDENTIFIER': 'com.beuri.BeuriFace',
            'TARGETED_DEVICE_FAMILY': '1', 'CODE_SIGN_STYLE': 'Automatic', 'DEVELOPMENT_TEAM': '',
            'GENERATE_INFOPLIST_FILE': 'NO', 'INFOPLIST_FILE': 'App/Info.plist',
            'ASSETCATALOG_COMPILER_APPICON_NAME': 'AppIcon', 'MARKETING_VERSION': '0.2.0',
            'CURRENT_PROJECT_VERSION': '2', 'SUPPORTED_PLATFORMS': 'iphoneos iphonesimulator',
            'SUPPORTS_MACCATALYST': 'NO', 'LD_RUNPATH_SEARCH_PATHS': '$(inherited) @executable_path/Frameworks',
        })
        entries = ' '.join(f'{key} = {q(value)};' for key,value in settings.items())
        configs.append(obj(scope+config, f'isa = XCBuildConfiguration; buildSettings = {{ {entries} }}; name = {config};'))
    config_lists[scope] = obj(scope+'configs', f'isa = XCConfigurationList; buildConfigurations = ({",".join(configs)},); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;')
target = obj('target', f'isa = PBXNativeTarget; buildConfigurationList = {config_lists["target"]}; buildPhases = ({source_phase},{framework_phase},{resource_phase},); buildRules = (); dependencies = (); name = BeuriFace; productName = BeuriFace; productReference = {product}; productType = "com.apple.product-type.application";')
project_id = obj('project', f'isa = PBXProject; attributes = {{ LastUpgradeCheck = 1600; }}; buildConfigurationList = {config_lists["project"]}; compatibilityVersion = "Xcode 14.0"; developmentRegion = ko; hasScannedForEncodings = 0; knownRegions = (ko,en,Base,); mainGroup = {group}; productRefGroup = {products}; projectDirPath = ""; projectRoot = ""; targets = ({target},);')
(project/'project.pbxproj').write_text('// !$*UTF8*$!\n{ archiveVersion = 1; classes = {}; objectVersion = 56; objects = {\n'+'\n'.join(objects)+f'\n}}; rootObject = {project_id}; }}\n', encoding='utf-8')
scheme = project/'xcshareddata/xcschemes'
scheme.mkdir(parents=True,exist_ok=True)
(scheme/'BeuriFace.xcscheme').write_text(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1600" version="1.3">
 <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target}" BuildableName="BeuriFace.app" BlueprintName="BeuriFace" ReferencedContainer="container:BeuriFace.xcodeproj"/></BuildActionEntry></BuildActionEntries></BuildAction>
 <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" allowLocationSimulation="NO"><BuildableProductRunnable runnableDebuggingMode="0"><BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{target}" BuildableName="BeuriFace.app" BlueprintName="BeuriFace" ReferencedContainer="container:BeuriFace.xcodeproj"/></BuildableProductRunnable></LaunchAction>
 <AnalyzeAction buildConfiguration="Debug"/>
 <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>''',encoding='utf-8')
info = {
    'CFBundleDevelopmentRegion': 'ko', 'CFBundleDisplayName': '베우리 페이스',
    'CFBundleExecutable': '$(EXECUTABLE_NAME)', 'CFBundleIdentifier': '$(PRODUCT_BUNDLE_IDENTIFIER)',
    'CFBundleInfoDictionaryVersion': '6.0', 'CFBundleName': 'BeuriFace', 'CFBundlePackageType': 'APPL',
    'CFBundleShortVersionString': '$(MARKETING_VERSION)', 'CFBundleVersion': '$(CURRENT_PROJECT_VERSION)',
    'LSRequiresIPhoneOS': True, 'NSCameraUsageDescription': '베우리의 눈·입·표정을 움직이기 위해 얼굴을 추적합니다. 카메라 영상은 저장하거나 전송하지 않습니다.',
    'NSLocalNetworkUsageDescription': '같은 네트워크의 베우리 PC로 얼굴 표정 수치를 전송합니다.',
    'UIApplicationSceneManifest': {'UIApplicationSupportsMultipleScenes':False,'UISceneConfigurations':{}},
    'UILaunchScreen': {}, 'UISupportedInterfaceOrientations': ['UIInterfaceOrientationPortrait'],
    'UIRequiredDeviceCapabilities':['arm64'],
}
(root/'App/Info.plist').write_bytes(plistlib.dumps(info,sort_keys=False))
print('Generated BeuriFace.xcodeproj, shared scheme, and Info.plist.')
