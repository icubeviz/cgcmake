include(CheckIncludeFileCXX)
include(bd_vray_checks)

# Newer V-Ray 7 SDKs (V-Ray 7.5: SDK folder "75", and the SDKs for 3ds Max 2026+)
# need: VS 2022, __SSE__ defined, zlib-ng and no valloc stub.
set(VRAY_SDK_NEW OFF)
if(VRAY_VERSION VERSION_GREATER_EQUAL 75 OR 3DSMAX_VERSION VERSION_GREATER_EQUAL 2026)
	set(VRAY_SDK_NEW ON)
endif()

if(3DSMAX_VERSION VERSION_EQUAL 2009)
	set(VRAY_VC "vc81r")
endif()
if(3DSMAX_VERSION VERSION_EQUAL 2010)
	set(VRAY_VC "vc91")
endif()
if(3DSMAX_VERSION VERSION_EQUAL 2011)
	set(VRAY_VC "vc91")
endif()
if(3DSMAX_VERSION VERSION_EQUAL 2012)
	set(VRAY_VC "vc91")
endif()
if(3DSMAX_VERSION VERSION_EQUAL 2013)
	set(VRAY_VC "vc101")
endif()
if(3DSMAX_VERSION VERSION_EQUAL 2014)
	set(VRAY_VC "vc101")
endif()
if(3DSMAX_VERSION VERSION_GREATER_EQUAL 2015)
	set(VRAY_VC "vc11")
endif()
if(3DSMAX_VERSION VERSION_GREATER_EQUAL 2018)
	set(VRAY_VC "vc14")
endif()

if(VRAY_VERSION VERSION_GREATER_EQUAL 60)
	set(VRAY_VC "vc14")
	if(VRAY_SDK_NEW)
		# V-Ray 7.5 SDK / SDK for 3ds Max 2026+ is built with VS 2022
		set(MSVC_COMPILER 2022)
	else()
		set(MSVC_COMPILER 2019)
	endif()

elseif(VRAY_VERSION VERSION_GREATER_EQUAL 40)
	set(VRAY_VC "vc14")

	if(3DSMAX_VERSION VERSION_LESS 2023)
		set(MSVC_COMPILER 2017)
	endif()
endif()

set(VRAY_FOR_3DSMAX_LIBPATH)
set(VRAY_FOR_3DSMAX_INCPATH)

if(WITH_CUSTOM_VRAY)
	set(VRAY_FOR_3DSMAX_INCPATH ${WITH_VRAY_INCPATH})
	set(VRAY_FOR_3DSMAX_LIBPATH ${WITH_VRAY_LIBPATH})
else()
	set(VRAY_FOR_3DSMAX_INCPATH
		${SDK_ROOT}/vray/3dsmax/${VRAY_VERSION}/${3DSMAX_VERSION}/include
	)

	set(VRAY_FOR_3DSMAX_LIBPATH
		${SDK_ROOT}/vray/3dsmax/${VRAY_VERSION}/${3DSMAX_VERSION}/lib
		${SDK_ROOT}/vray/3dsmax/${VRAY_VERSION}/${3DSMAX_VERSION}/lib/${ARCH}
		${SDK_ROOT}/vray/3dsmax/${VRAY_VERSION}/${3DSMAX_VERSION}/lib/${ARCH}/${VRAY_VC}
	)
endif()

message_array("Using V-Ray for 3dsmax SDK include path" VRAY_FOR_3DSMAX_INCPATH)
message_array("Using V-Ray for 3dsmax SDK library path" VRAY_FOR_3DSMAX_LIBPATH)

set(CMAKE_REQUIRED_INCLUDES "${CMAKE_REQUIRED_INCLUDES};${VRAY_FOR_3DSMAX_INCPATH}")

set(VRAY_LIB_SUFFIX "_s")

if(3DSMAX_VERSION STREQUAL 2009)
	set(VRAY_LIB_SUFFIX "_sr")
endif()

set(VRAY_LIB_VERSION ${3DSMAX_VERSION})
if(3DSMAX_VERSION STREQUAL 2014 AND VRAY_VERSION LESS 30)
	set(VRAY_LIB_VERSION 2013)
endif()

set(VRAY_FOR_3DSMAX_DEFINITIONS
	-DVRAY_EXPORTS
)

set(VRAY_FOR_3DSMAX_LIBS
	plugman${VRAY_LIB_SUFFIX}
	putils${VRAY_LIB_SUFFIX}
	rayserver${VRAY_LIB_SUFFIX}
	vutils${VRAY_LIB_SUFFIX}

	vrender${VRAY_LIB_VERSION}
)

if(VRAY_SDK_NEW)
	# V-Ray 7.5 SDK / SDK for 3ds Max 2026+ ships zlib-ng instead of zlib
	list(APPEND VRAY_FOR_3DSMAX_LIBS zlib_ng${VRAY_LIB_SUFFIX})
else()
	list(APPEND VRAY_FOR_3DSMAX_LIBS zlib${VRAY_LIB_SUFFIX})
endif()

if(VRAY_VERSION VERSION_GREATER_EQUAL 60)
	list(APPEND VRAY_FOR_3DSMAX_LIBS vray)
else()
	list(APPEND VRAY_FOR_3DSMAX_LIBS vray${VRAY_LIB_VERSION})
endif()

# Intel libs (from V-Ray SDK, < 4.x only)
if(VRAY_VERSION LESS 40)
	list(APPEND VRAY_FOR_3DSMAX_LIBS
		libirc
		libircmt
		libmmd
		libmmt
	)
endif()

if(VRAY_VERSION GREATER_EQUAL 51)
	list(APPEND VRAY_FOR_3DSMAX_DEFINITIONS
		-DWITH_DR1
	)
endif()

if(VRAY_SDK_NEW)
	# V-Ray 7.5 SDK / SDK for 3ds Max 2026+ (vutils_intrinsics.h) requires __SSE__,
	# which MSVC never defines on its own (x64 always has SSE/SSE2).
	list(APPEND VRAY_FOR_3DSMAX_DEFINITIONS
		-D__SSE__
		-D__SSE2__
	)
endif()

macro(bd_init_vray_for_3dsmax)
	find_path(HAVE_PTRARRAY_HPP ptrarray.hpp PATHS ${VRAY_FOR_3DSMAX_INCPATH})
	if(HAVE_PTRARRAY_HPP)
		list(APPEND VRAY_FOR_3DSMAX_DEFINITIONS
			-DVRAY_HAVE_PTRARRAY
		)
	endif()

	if(VRAY_VERSION VERSION_GREATER_EQUAL 30)
		find_path(HAS_SHADEDATA_NEW shadedata_new.h PATHS ${VRAY_FOR_3DSMAX_INCPATH})
		if(HAS_SHADEDATA_NEW)
			list(APPEND VRAY_FOR_3DSMAX_DEFINITIONS
				-DVRAY_HAVE_SHADEDATA_NEW
			)
		endif()
	endif()

	CHECK_INCLUDE_FILE_CXX(vassert.h VRAY_HAS_VASSERT)
	if(VRAY_HAS_VASSERT)
		list(APPEND VRAY_FOR_3DSMAX_DEFINITIONS
			-DVRAY_HAS_VASSERT
			# $<$<CONFIG:Debug>:VASSERT_ENABLED>
		)
	endif()

	CHECK_INCLUDE_FILE_CXX(mesh_objects_info.h VRAY_HAS_MESH_OBJECTS_INFO)
	if(VRAY_HAS_MESH_OBJECTS_INFO)
		list(APPEND VRAY_FOR_3DSMAX_DEFINITIONS
			-DVRAY_HAS_MESH_OBJECTS_INFO
		)
	endif()

	bd_vray_detect_vray_version("${VRAY_FOR_3DSMAX_INCPATH}" "${VRAY_FOR_3DSMAX_LIBPATH}")
	list(APPEND VRAY_FOR_3DSMAX_DEFINITIONS
		-DVRAY_VERSION=${VRAY_VERSION}
	)

	find_path(VALLOC_CPP newdeleteoverload.cpp
		PATHS
			${VRAY_FOR_3DSMAX_INCPATH}
		PATH_SUFFIXES
			valloc_impl
		NO_DEFAULT_PAT
	)
endmacro()

function(bd_vray_for_3dsmax_setup_target _target)
	if(VALLOC_CPP)
		set(VALLOC_FILES
			${VALLOC_CPP}/newdeleteoverload.cpp
		)
		if(NOT VRAY_SDK_NEW)
			# V-Ray 7.5 SDK / SDK for 3ds Max 2026+: vray.dll (vray.lib) already exports the valloc
			# functions, so compiling the stub as well causes LNK2005 duplicate symbols.
			list(APPEND VALLOC_FILES ${VALLOC_CPP}/vallocstub.cpp)
		endif()

		target_sources(${_target} PRIVATE ${VALLOC_FILES})

		source_group("V-Ray SDK" FILES ${VALLOC_FILES})
	endif()

	target_compile_definitions(${_target} PRIVATE ${VRAY_FOR_3DSMAX_DEFINITIONS})

	if(VRAY_SDK_NEW)
		# V-Ray 7.5 SDK headers use C++17 ("if constexpr", std::is_same_v...).
		# 3ds Max 2024+ already builds as C++17; older Max versions default to C++14.
		set_target_properties(${_target} PROPERTIES CXX_STANDARD 17 CXX_STANDARD_REQUIRED ON)
		if(3DSMAX_VERSION VERSION_LESS 2024)
			# Older 3ds Max SDK headers may still use std::unary_function etc., removed in C++17.
			target_compile_definitions(${_target} PRIVATE _HAS_AUTO_PTR_ETC=1)
		endif()
	endif()
	target_include_directories(${_target}
		PRIVATE
			${VRAY_FOR_3DSMAX_INCPATH}
			${VRAY_FOR_3DSMAX_INCPATH}/maxutils # Introduced in 4.2
	)
	target_link_directories(${_target}    PRIVATE ${VRAY_FOR_3DSMAX_LIBPATH})
	target_link_libraries(${_target}      PRIVATE ${VRAY_FOR_3DSMAX_LIBS})
endfunction()
