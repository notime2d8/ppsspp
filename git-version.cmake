set(GIT_VERSION_FILE "${OUTPUT_DIR}/git-version.cpp")
set(GIT_VERSION "unknown")
set(GIT_VERSION_UPDATE "1")

find_package(Git)
if(NOT "$ENV{PPSSPP_VERSION}" STREQUAL "")
	# The build says which version it is, for a clone without the release's tag (git describe would name an older one).
	set(GIT_VERSION "$ENV{PPSSPP_VERSION}")
elseif(GIT_FOUND AND EXISTS "${SOURCE_DIR}/.git/")
	execute_process(COMMAND ${GIT_EXECUTABLE} describe --always
		WORKING_DIRECTORY ${SOURCE_DIR}
		RESULT_VARIABLE exit_code
		OUTPUT_VARIABLE GIT_VERSION)
	if(NOT ${exit_code} EQUAL 0)
		message(WARNING "git describe failed, unable to include version.")
	endif()
	string(STRIP ${GIT_VERSION} GIT_VERSION)
else()
	message(WARNING "git not found, unable to include version.")
endif()

if(EXISTS ${GIT_VERSION_FILE})
	# Don't update if marked not to update.
	file(STRINGS ${GIT_VERSION_FILE} match
		REGEX "PPSSPP_GIT_VERSION_NO_UPDATE 1")
	if(NOT ${match} EQUAL "")
		set(GIT_VERSION_UPDATE "0")
	endif()

	# Let's also skip if it's the same.
	string(REPLACE "." "\\." GIT_VERSION_ESCAPED ${GIT_VERSION})
	file(STRINGS ${GIT_VERSION_FILE} match
		REGEX "PPSSPP_GIT_VERSION = \"${GIT_VERSION_ESCAPED}\";")
	if(NOT ${match} EQUAL "")
		set(GIT_VERSION_UPDATE "0")
	endif()
endif()

set(code_string "// This is a generated file.\n\n"
	"const char *PPSSPP_GIT_VERSION = \"${GIT_VERSION}\"\;\n\n"
	"// If you don't want this file to update/recompile, change to 1.\n"
	"#define PPSSPP_GIT_VERSION_NO_UPDATE 0\n")

if ("${GIT_VERSION_UPDATE}" EQUAL "1")
	file(WRITE ${GIT_VERSION_FILE} ${code_string})
endif()

# Windows/win-version.h for ppsspp.rc, as git-version-gen.cmd writes it (cross builds).
if(WIN_VERSION_FILE)
	set(WIN_VERSION_COMMA "0,0,0,0")
	if(GIT_VERSION MATCHES "^v([0-9]+)\\.([0-9]+)\\.?([0-9]*)-?([0-9]*)")
		set(v3 "${CMAKE_MATCH_3}")
		set(v4 "${CMAKE_MATCH_4}")
		if(v3 STREQUAL "")
			set(v3 0)
		endif()
		if(v4 STREQUAL "")
			set(v4 0)
		endif()
		set(WIN_VERSION_COMMA "${CMAKE_MATCH_1},${CMAKE_MATCH_2},${v3},${v4}")
	endif()
	set(win_string "// This is a generated file.\n// GIT_VERSION=${GIT_VERSION}\n\n"
		"#define PPSSPP_WIN_VERSION_STRING \"${GIT_VERSION}\"\n"
		"#define PPSSPP_WIN_VERSION_COMMA ${WIN_VERSION_COMMA}\n")
	set(win_old "")
	if(EXISTS ${WIN_VERSION_FILE})
		file(READ ${WIN_VERSION_FILE} win_old)
	endif()
	string(CONCAT win_new ${win_string})
	if(NOT win_old STREQUAL win_new)
		file(WRITE ${WIN_VERSION_FILE} ${win_new})
	endif()
endif()
