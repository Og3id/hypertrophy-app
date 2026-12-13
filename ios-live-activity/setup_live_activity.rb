require 'xcodeproj'
require 'fileutils'

project_path = 'ios/App/App.xcodeproj'
project = Xcodeproj::Project.open(project_path)

app_target = project.targets.find { |t| t.name == 'App' }
raise "Target App non trovato" unless app_target

# 1. Abilita Live Activities su Info.plist dell'app principale
app_plist_path = 'ios/App/App/Info.plist'
app_plist = Xcodeproj::Plist.read_from_path(app_plist_path)
app_plist['NSSupportsLiveActivities'] = true
Xcodeproj::Plist.write_to_path(app_plist, app_plist_path)

# 2. Copia RestTimerAttributes.swift e LiveActivityPlugin.swift nel target App
app_group = project.main_group.find_subpath('App', true)
['RestTimerAttributes.swift', 'LiveActivityPlugin.swift'].each do |fname|
  dest = "ios/App/App/#{fname}"
  FileUtils.cp("ios-live-activity/#{fname}", dest)
  file_ref = app_group.new_file(fname)
  app_target.source_build_phase.add_file_reference(file_ref)
end

# 3. Registra LiveActivityPlugin in CapacitorView.swift (Capacitor 8/9 SceneDelegate)
cap_view_path = 'ios/App/App/CapacitorView.swift'
if File.exist?(cap_view_path)
  cap_view_src = File.read(cap_view_path)
  unless cap_view_src.include?('LiveActivityPlugin')
    if cap_view_src.include?('override func capacitorDidLoad()')
      cap_view_src.sub!(
        'override func capacitorDidLoad() {',
        "override func capacitorDidLoad() {\n        bridge?.registerPluginInstance(LiveActivityPlugin())"
      )
    else
      cap_view_src.sub!(
        /class CapacitorView[^{]*\{/,
        "\\0\n    override func capacitorDidLoad() {\n        super.capacitorDidLoad()\n        bridge?.registerPluginInstance(LiveActivityPlugin())\n    }\n"
      )
    end
    File.write(cap_view_path, cap_view_src)
  end
else
  app_delegate_path = 'ios/App/App/AppDelegate.swift'
  delegate_src = File.read(app_delegate_path)
  unless delegate_src.include?('LiveActivityPlugin')
    register_snippet = <<~SWIFT
      DispatchQueue.main.async {
              if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                 let vc = scene.windows.first?.rootViewController as? CAPBridgeViewController {
                  vc.bridge?.registerPluginInstance(LiveActivityPlugin())
              }
          }
          return true
    SWIFT
    delegate_src.sub!('return true', register_snippet.strip)
    File.write(app_delegate_path, delegate_src)
  end
end

# 4. Crea il target Widget Extension (RestTimerWidgetExtension)
ext_name = 'RestTimerWidgetExtension'
ext_dir = "ios/App/#{ext_name}"
FileUtils.mkdir_p(ext_dir)

['RestTimerAttributes.swift', 'RestTimerLiveActivityWidget.swift'].each do |fname|
  FileUtils.cp("ios-live-activity/#{fname}", "#{ext_dir}/#{fname}")
end

ext_plist_path = "#{ext_dir}/Info.plist"
ext_plist = {
  'CFBundleDevelopmentRegion' => '$(DEVELOPMENT_LANGUAGE)',
  'CFBundleDisplayName' => 'Hypertrophy Timer',
  'CFBundleExecutable' => '$(EXECUTABLE_NAME)',
  'CFBundleIdentifier' => '$(PRODUCT_BUNDLE_IDENTIFIER)',
  'CFBundleInfoDictionaryVersion' => '6.0',
  'CFBundleName' => '$(PRODUCT_NAME)',
  'CFBundlePackageType' => '$(PRODUCT_BUNDLE_PACKAGE_TYPE)',
  'CFBundleShortVersionString' => '1.0',
  'CFBundleVersion' => '1',
  'NSExtension' => {
    'NSExtensionPointIdentifier' => 'com.apple.widgetkit-extension'
  }
}
Xcodeproj::Plist.write_to_path(ext_plist, ext_plist_path)

ext_target = project.new_target(:app_extension, ext_name, :ios, '16.2')
ext_group = project.main_group.new_group(ext_name, ext_name)

['RestTimerAttributes.swift', 'RestTimerLiveActivityWidget.swift'].each do |fname|
  fref = ext_group.new_file(fname)
  ext_target.source_build_phase.add_file_reference(fref)
end
ext_group.new_file('Info.plist')

ext_target.build_configurations.each do |config|
  config.build_settings['PRODUCT_NAME'] = ext_name
  config.build_settings['PRODUCT_MODULE_NAME'] = ext_name
  config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.hypertrophy.app.RestTimerWidget'
  config.build_settings['INFOPLIST_FILE'] = "#{ext_name}/Info.plist"
  config.build_settings['SWIFT_VERSION'] = '5.0'
  config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.2'
  config.build_settings['TARGETED_DEVICE_FAMILY'] = '1,2'
  config.build_settings['GENERATE_INFOPLIST_FILE'] = 'NO'
  config.build_settings['CODE_SIGN_STYLE'] = 'Automatic'
  config.build_settings['SKIP_INSTALL'] = 'YES'
end

['ActivityKit.framework', 'WidgetKit.framework', 'SwiftUI.framework'].each do |fw|
  ext_target.frameworks_build_phase.add_file_reference(
    project.frameworks_group.new_file("System/Library/Frameworks/#{fw}", :sdk_root)
  )
end

# 5. Incorpora l'estensione dentro App.app/PlugIns
app_target.add_dependency(ext_target)
embed_phase = app_target.new_copy_files_build_phase('Embed App Extensions')
embed_phase.dst_subfolder_spec = '13'
build_file = embed_phase.add_file_reference(ext_target.product_reference)
build_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }

project.save
puts "Live Activity Widget Extension configurata con successo!"
