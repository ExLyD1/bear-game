extends GdUnitTestSuite
## F0.2: Android export preset and APK builder.


func test_android_preset_matches_the_spec() -> void:
	assert_bool(FileAccess.file_exists("res://export_presets.cfg")).is_true()
	var text: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_str(text).contains('name="Android"')
	assert_str(text).contains("gradle_build/use_gradle_build=false")
	assert_str(text).contains("architectures/arm64-v8a=true")
	assert_str(text).contains("architectures/armeabi-v7a=false")
	assert_str(text).contains('package/unique_name="com.yakhnii.bearcamp"')
	assert_str(text).contains('package/name="Bear Camp"')
	assert_str(text).contains("package/signed=true")
	assert_str(text).contains("screen/immersive_mode=true")
	assert_str(text).contains("permissions/vibrate=true")
	assert_str(text).contains("tests/*")
	assert_str(text).contains("addons/gdUnit4/*")
	assert_bool(text.contains("keystore/release_password")).is_false()


func test_build_apk_script_exports_and_verifies() -> void:
	assert_bool(FileAccess.file_exists("res://tools/build_apk.sh")).is_true()
	var text: String = FileAccess.get_file_as_string("res://tools/build_apk.sh")
	assert_str(text).contains("--export-debug")
	assert_str(text).contains("dist/bear-camp.apk")
	assert_str(text).contains("apksigner")
