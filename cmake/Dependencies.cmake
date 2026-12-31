# Locate installed packages for the compiler and architecture of this build.
# Sibling matrix installs are preferred; FlexASIO installs supply cxxopts and
# libsndfile, and act as a fallback for the other packages.

function(asiotest_detect_variant out_compiler out_arch out_flexasio_dir)
	if(CMAKE_CXX_COMPILER_ID STREQUAL "Clang")
		set(_compiler "clang")
		set(_flexasio_compiler "Clang")
	else()
		set(_compiler "msvc")
		set(_flexasio_compiler "Release")
	endif()

	if(CMAKE_SIZEOF_VOID_P EQUAL 4)
		set(_arch "x86")
	elseif(CMAKE_SIZEOF_VOID_P EQUAL 8)
		set(_arch "x64")
	else()
		message(FATAL_ERROR "ASIOTest builds for x86 and x64 only.")
	endif()

	set(${out_compiler} "${_compiler}" PARENT_SCOPE)
	set(${out_arch} "${_arch}" PARENT_SCOPE)
	set(${out_flexasio_dir} "${_arch}-${_flexasio_compiler}" PARENT_SCOPE)
endfunction()

function(asiotest_dependency_prefixes out_prefixes compiler arch flexasio_dir)
	get_filename_component(_parent "${CMAKE_SOURCE_DIR}" DIRECTORY)
	set(_candidates
		"${_parent}/ASIOUtil/build/all/install/${compiler}/${arch}"
		"${_parent}/cpplog/build/all/install/${compiler}/${arch}"
		"${_parent}/FlexASIO/src/out/install/${flexasio_dir}"
	)

	set(_prefixes "")
	foreach(_candidate IN LISTS _candidates)
		file(TO_CMAKE_PATH "${_candidate}" _candidate)
		if(EXISTS "${_candidate}")
			list(APPEND _prefixes "${_candidate}")
		endif()
	endforeach()
	set(${out_prefixes} "${_prefixes}" PARENT_SCOPE)
endfunction()

function(asiotest_apply_dependency_prefixes)
	asiotest_detect_variant(_compiler _arch _flexasio_dir)
	asiotest_dependency_prefixes(_discovered "${_compiler}" "${_arch}" "${_flexasio_dir}")

	set(_prefix_path "")
	foreach(_prefix IN LISTS CMAKE_PREFIX_PATH)
		file(TO_CMAKE_PATH "${_prefix}" _prefix)
		if(EXISTS "${_prefix}" AND NOT _prefix IN_LIST _prefix_path)
			list(APPEND _prefix_path "${_prefix}")
		endif()
	endforeach()
	foreach(_prefix IN LISTS _discovered)
		if(NOT _prefix IN_LIST _prefix_path)
			list(APPEND _prefix_path "${_prefix}")
		endif()
	endforeach()
	set(CMAKE_PREFIX_PATH "${_prefix_path}" CACHE STRING "Package install prefixes for this ASIOTest variant" FORCE)
	set(CMAKE_PREFIX_PATH "${_prefix_path}" PARENT_SCOPE)

	message(STATUS "ASIOTest variant: ${_compiler} ${_arch}")
	if(_prefix_path)
		message(STATUS "ASIOTest CMAKE_PREFIX_PATH: ${_prefix_path}")
	endif()
endfunction()
