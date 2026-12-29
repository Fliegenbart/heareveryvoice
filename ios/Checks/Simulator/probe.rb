require 'xcodeproj'
proj = Xcodeproj::Project.open('HearEveryVoice.xcodeproj')
app=proj.targets.first
t=proj.new_target(:ui_test_bundle,'TouchChecks',:ios,'17.0')
t.add_dependency(app)
t.source_build_phase.add_file_reference(proj.main_group.new_file('Inspect.swift'))
t.build_configurations.each do |c|
 c.build_settings.merge!({'SWIFT_VERSION'=>'5.0','IPHONEOS_DEPLOYMENT_TARGET'=>'17.0','TARGETED_DEVICE_FAMILY'=>'1','GENERATE_INFOPLIST_FILE'=>'YES','PRODUCT_BUNDLE_IDENTIFIER'=>'de.fliegenbart.heareveryvoice.touchchecks','TEST_TARGET_NAME'=>'HearEveryVoice'})
end
proj.save
scheme = Xcodeproj::XCScheme.new
scheme.configure_with_targets(app,t,launch_target:true)
scheme.save_as(proj.path,'Probe',true)
