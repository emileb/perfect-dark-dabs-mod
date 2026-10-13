LOCAL_PATH := $(call my-dir)/../../

PD_DABS_PATH := $(LOCAL_PATH)

# Generated headers, version info and language packs (what CMake makes on desktop)
PD_DABS_GEN := $(shell $(PD_DABS_PATH)/src/android/generate.sh >&2 || echo failed)
ifneq ($(PD_DABS_GEN),)
    $(error perfect_dark_dabs: src/android/generate.sh failed)
endif

PD_DABS_COMMON_CFLAGS := -DMATCHING=0 -DPIRACYCHECKS=0 -DROM_SIZE=32 -DAVOID_UB=1 -D_LANGUAGE_C=1 -DPAL=0 -DVERSION=2
ifneq ($(filter arm64-v8a x86_64,$(TARGET_ARCH_ABI)),)
    PD_DABS_COMMON_CFLAGS += -DPLATFORM_64BIT=1
endif

PD_DABS_RECAST_INCLUDES := $(PD_DABS_PATH)/port/src/external/recastnavigation/Recast/Include \
                           $(PD_DABS_PATH)/port/src/external/recastnavigation/Detour/Include \
                           $(PD_DABS_PATH)/port/src/external/recastnavigation/DetourCrowd/Include \
                           $(PD_DABS_PATH)/port/src/external/recastnavigation/DetourTileCache/Include

# RARLAB's unrar, for .rar mod downloads
include $(CLEAR_VARS)
LOCAL_PATH := $(PD_DABS_PATH)
LOCAL_MODULE := pd_dabs_unrar
LOCAL_CPPFLAGS := -std=c++20 -w -DRARDLL -DSILENT -D_FILE_OFFSET_BITS=64 -D_LARGEFILE_SOURCE -fexceptions
# bionic has utimensat but no lutimes
LOCAL_CPPFLAGS += -DUNIX_TIME_NS
PD_DABS_UNRAR := strlist strfn pathfn smallfn global file filefn filcreat archive arcread unicode \
                 system crypt crc rawread encname resource match timefn rdwrfn consio options \
                 errhnd rarvm secpassword rijndael getbits sha1 sha256 blake2s hash extinfo \
                 extract volume list find unpack headers threadpool rs16 cmddata ui largepage \
                 filestr scantree dll qopen
LOCAL_SRC_FILES := $(foreach f,$(PD_DABS_UNRAR),port/src/external/unrar/$(f).cpp)
include $(BUILD_STATIC_LIBRARY)

# HDiffPatch's patch half
include $(CLEAR_VARS)
LOCAL_PATH := $(PD_DABS_PATH)
LOCAL_MODULE := pd_dabs_hdp
PD_DABS_HDP := port/src/external/hdiffpatch
LOCAL_CFLAGS := -w -O2 -D_GNU_SOURCE -D_FILE_OFFSET_BITS=64 -D_IS_USED_MULTITHREAD=0 -D_IS_NEED_WINDOW_DIFF=0
LOCAL_C_INCLUDES := $(PD_DABS_PATH)/$(PD_DABS_HDP)
LOCAL_SRC_FILES := $(PD_DABS_HDP)/hdpglue.c \
                   $(PD_DABS_HDP)/file_for_patch.c \
                   $(PD_DABS_HDP)/libHDiffPatch/HPatch/patch.c \
                   $(PD_DABS_HDP)/libHDiffPatch/HDiff/private_diff/limit_mem_diff/adler_roll.c \
                   $(PD_DABS_HDP)/dirDiffPatch/dir_patch/dir_patch.c \
                   $(PD_DABS_HDP)/dirDiffPatch/dir_patch/dir_patch_tools.c \
                   $(PD_DABS_HDP)/dirDiffPatch/dir_patch/new_dir_output.c \
                   $(PD_DABS_HDP)/dirDiffPatch/dir_patch/new_stream.c \
                   $(PD_DABS_HDP)/dirDiffPatch/dir_patch/ref_stream.c \
                   $(PD_DABS_HDP)/dirDiffPatch/dir_patch/res_handle_limit.c
include $(BUILD_STATIC_LIBRARY)

# Recast/Detour, for the simulants' navmesh
include $(CLEAR_VARS)
LOCAL_PATH := $(PD_DABS_PATH)
LOCAL_MODULE := pd_dabs_recast
LOCAL_CPPFLAGS := -std=c++20 -w -O2 -DDT_POLYREF64=1 -DDT_VIRTUAL_QUERYFILTER=1
LOCAL_C_INCLUDES := $(PD_DABS_RECAST_INCLUDES)
LOCAL_SRC_FILES := $(subst $(PD_DABS_PATH)/,,$(wildcard $(PD_DABS_PATH)/port/src/external/recastnavigation/Recast/Source/*.cpp \
                                                         $(PD_DABS_PATH)/port/src/external/recastnavigation/Detour/Source/*.cpp \
                                                         $(PD_DABS_PATH)/port/src/external/recastnavigation/DetourCrowd/Source/*.cpp \
                                                         $(PD_DABS_PATH)/port/src/external/recastnavigation/DetourTileCache/Source/*.cpp))
include $(BUILD_STATIC_LIBRARY)

# The game
include $(CLEAR_VARS)
LOCAL_PATH := $(PD_DABS_PATH)
LOCAL_MODULE := pd_dabs

# The decomp passes non-literal format strings to sprintf
LOCAL_DISABLE_FORMAT_STRING_CHECKS := true
LOCAL_CFLAGS := $(PD_DABS_COMMON_CFLAGS)
LOCAL_CFLAGS += -D__MOBILE__ -DENGINE_NAME=\"perfect_dark_dabs\" -DPERFECT_DARK
LOCAL_CFLAGS += -funsigned-char -fno-strict-aliasing -fno-inline-functions -fwrapv
LOCAL_CFLAGS += -include $(PD_DABS_PATH)/src/generated/android/versioninfo.h
LOCAL_CFLAGS += -DDT_POLYREF64=1 -DDT_VIRTUAL_QUERYFILTER=1
# Ghost Trials, the online lobby and its rooms go over HTTPS
LOCAL_CFLAGS += -DPD_HAVE_CURL
LOCAL_CFLAGS += -Wno-error -Wno-format-security -Wno-constant-conversion -Wno-implicit-const-int-float-conversion -Wno-address \
                -Wno-empty-body -Wno-int-in-bool-context -Wno-misleading-indentation -Wno-missing-braces -Wno-multichar \
                -Wno-tautological-compare -Wno-unused-but-set-variable -Wno-unused-value -Wno-unused-variable -Wno-pointer-sign \
                -Wno-unused-function
# No unwind tables for C: nothing unwinds through it, saves about 1MB
LOCAL_CONLYFLAGS := -std=gnu11 -fno-asynchronous-unwind-tables -fno-unwind-tables
LOCAL_CPPFLAGS := -std=c++20

LOCAL_C_INCLUDES := $(PD_DABS_PATH)/include \
                    $(PD_DABS_PATH)/include/PR \
                    $(PD_DABS_PATH)/src/include \
                    $(PD_DABS_PATH)/src/generated/android/ntsc-final \
                    $(PD_DABS_PATH)/src/generated/android \
                    $(PD_DABS_PATH)/src/lib/ultra/audio \
                    $(PD_DABS_PATH)/port/include \
                    $(PD_DABS_RECAST_INCLUDES)

LOCAL_C_INCLUDES += $(SDL_INCLUDE_PATHS) \
                    $(TOP_DIR)/MobileTouchControls \
                    $(TOP_DIR)/Clibs_OpenTouch \
                    $(TOP_DIR)/Clibs_OpenTouch/alpha

# Clibs_OpenTouch sources
LOCAL_SRC_FILES := ../../Clibs_OpenTouch/alpha/android_jni.cpp \
                   ../../Clibs_OpenTouch/alpha/touch_interface.cpp \
                   ../../Clibs_OpenTouch/touch_interface_base.cpp

# Game and port sources, as CMakeLists.txt globs them
PD_DABS_FIND = $(subst $(PD_DABS_PATH)/,,$(shell find $(PD_DABS_PATH)/$(1) -name "$(2)"))
LOCAL_SRC_FILES += $(call PD_DABS_FIND,src/game,*.c)
LOCAL_SRC_FILES += $(filter-out port/src/external/hdiffpatch/%,$(call PD_DABS_FIND,port,*.c))
LOCAL_SRC_FILES += $(filter-out port/src/external/unrar/% port/src/external/recastnavigation/% port/fast3d/gfx_vulkan.cpp,$(call PD_DABS_FIND,port,*.cpp))
LOCAL_SRC_FILES += src/generated/android/langpacks.c

# Android bridge
LOCAL_SRC_FILES += $(subst $(PD_DABS_PATH)/,,$(wildcard $(PD_DABS_PATH)/src/android/*.c))

LOCAL_SRC_FILES += $(subst $(PD_DABS_PATH)/,,$(wildcard $(PD_DABS_PATH)/src/lib/mp3/*.c))
LOCAL_SRC_FILES += $(subst $(PD_DABS_PATH)/,,$(wildcard $(PD_DABS_PATH)/src/lib/naudio/*.c))
LOCAL_SRC_FILES += $(subst $(PD_DABS_PATH)/,,$(wildcard $(PD_DABS_PATH)/src/lib/ultra/audio/*.c))
LOCAL_SRC_FILES += $(subst $(PD_DABS_PATH)/,,$(wildcard $(PD_DABS_PATH)/src/lib/ultra/gu/*.c))

LOCAL_SRC_FILES += src/lib/ultra/io/vimodentsclan1.c \
                   src/lib/ultra/io/vimodepallan1.c \
                   src/lib/ultra/io/vimodempallan1.c \
                   src/lib/ultra/io/vitbl.c \
                   src/lib/ailist.c \
                   src/lib/anim.c \
                   src/lib/args.c \
                   src/lib/audiodma.c \
                   src/lib/audiomgr.c \
                   src/lib/base.c \
                   src/lib/collision.c \
                   src/lib/debughud.c \
                   src/lib/dma.c \
                   src/lib/fault.c \
                   src/lib/joy.c \
                   src/lib/lib_2f490_c.c \
                   src/lib/lib_2fc60.c \
                   src/lib/lib_3e3e0.c \
                   src/lib/lib_04f60nb.c \
                   src/lib/lib_17ce0.c \
                   src/lib/lib_034d0.c \
                   src/lib/lib_39c80.c \
                   src/lib/lib_15850.c \
                   src/lib/mema.c \
                   src/lib/memp.c \
                   src/lib/model.c \
                   src/lib/modelasm_c.c \
                   src/lib/mp3.c \
                   src/lib/mtx_c.c \
                   src/lib/mtx.c \
                   src/lib/music.c \
                   src/lib/path.c \
                   src/lib/profile.c \
                   src/lib/rdp.c \
                   src/lib/rmon.c \
                   src/lib/rng_c.c \
                   src/lib/rzip_c.c \
                   src/lib/snd.c \
                   src/lib/speaker.c \
                   src/lib/varsinit.c \
                   src/lib/vi.c \
                   src/textureconfig.c

LOCAL_LDLIBS := -lEGL -ldl -llog -lz -lm -lc -lGLESv2
# Export only the JNI entry points (src/android/exports.map)
LOCAL_LDFLAGS := -Wl,--version-script=$(PD_DABS_PATH)/src/android/exports.map -Wl,--exclude-libs,ALL
LOCAL_STATIC_LIBRARIES := pd_dabs_unrar pd_dabs_hdp pd_dabs_recast logwritter curl openssl_ssl openssl_crypto
LOCAL_SHARED_LIBRARIES := touchcontrols SDL2 saffal

include $(BUILD_SHARED_LIBRARY)
