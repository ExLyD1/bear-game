extends GdUnitTestSuite
## F0.1: the toolchain installer exists and is safe to run again.


func test_setup_script_exists_and_installs_into_toolchain() -> void:
	assert_bool(FileAccess.file_exists("res://tools/setup.sh")).is_true()
	var text: String = FileAccess.get_file_as_string("res://tools/setup.sh")
	assert_str(text).contains(".toolchain")
	assert_str(text).contains("4.7.2")
	assert_str(text).contains("bpy==5.3.1")
	assert_bool(text.contains("set -euo pipefail")).is_true()


func test_toolchain_folder_is_ignored_by_godot_when_present() -> void:
	# .toolchain is gitignored; when setup has run it must carry a .gdignore so
	# Godot never imports the JDK or the Android SDK.
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://.toolchain")):
		assert_bool(FileAccess.file_exists("res://.toolchain/.gdignore")).is_true()
