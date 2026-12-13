// SPDX-License-Identifier: Apache-2.0

#include <errno.h>
#include <linux/input-event-codes.h>
#include <mntent.h>
#include <stdio.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/stat.h>
#include <unistd.h>

#include <android-base/logging.h>
#include <private/android_filesystem_config.h>

#include "recovery_ui/device.h"
#include "recovery_ui/screen_ui.h"

namespace {

constexpr char kMetadataMount[] = "/metadata";
constexpr char kMetadataBlockDevice[] = "/dev/block/bootdevice/by-name/metadata";
constexpr char kOtaMetadataDirectory[] = "/metadata/ota";
constexpr char kOtaSnapshotsDirectory[] = "/metadata/ota/snapshots";

bool EnsureOtaDirectory(const char* path) {
  if (mkdir(path, 0750) == 0) {
    if (chown(path, AID_ROOT, AID_SYSTEM) != 0) {
      PLOG(ERROR) << "Cannot set ownership on " << path;
    }
    return true;
  }

  if (errno == EEXIST) {
    struct stat existing {};
    if (lstat(path, &existing) != 0) {
      PLOG(ERROR) << "Cannot inspect " << path;
      return false;
    }
    if (!S_ISDIR(existing.st_mode)) {
      LOG(ERROR) << path << " exists and is not a directory";
      return false;
    }
    return true;
  }

  PLOG(ERROR) << "Cannot create " << path;
  return false;
}

// Recovery formats /metadata during a reset. Android normally makes this
// directory on boot, but sideload also needs it before Android has run.
void PrepareOtaMetadata() {
  FILE* mounts = setmntent("/proc/mounts", "r");
  if (!mounts) {
    PLOG(ERROR) << "Cannot read mount table for OTA metadata";
    return;
  }

  bool already_mounted = false;
  while (const auto* entry = getmntent(mounts)) {
    if (strcmp(entry->mnt_dir, kMetadataMount) == 0) {
      already_mounted = true;
      break;
    }
  }
  const bool mount_table_error = ferror(mounts);
  endmntent(mounts);
  if (mount_table_error) {
    LOG(ERROR) << "Cannot finish reading mount table for OTA metadata";
    return;
  }

  // Match mist's recovery fstab. Do not format /metadata if mounting fails.
  if (!already_mounted &&
      mount(kMetadataBlockDevice, kMetadataMount, "f2fs", MS_NOATIME | MS_NOSUID | MS_NODEV,
            "discard") != 0) {
    PLOG(ERROR) << "Cannot mount /metadata to prepare OTA snapshots";
    return;
  }

  if (EnsureOtaDirectory(kOtaMetadataDirectory)) {
    EnsureOtaDirectory(kOtaSnapshotsDirectory);
  }

  if (!already_mounted && umount(kMetadataMount) != 0) {
    PLOG(ERROR) << "Cannot unmount /metadata after preparing OTA snapshots";
  }
}

class MistRecoveryDevice final : public Device {
 public:
  MistRecoveryDevice() : Device(new ScreenRecoveryUI) {}

  void StartRecovery() override { PrepareOtaMetadata(); }

  bool PostWipeData() override {
    PrepareOtaMetadata();
    return true;
  }

  int HandleMenuKey(int key, bool visible) override {
    // A swipe moves the highlight even when all menu items already fit on screen.
    switch (key) {
      case KEY_SCROLLUP:
        key = KEY_UP;
        break;
      case KEY_SCROLLDOWN:
        key = KEY_DOWN;
        break;
    }
    return Device::HandleMenuKey(key, visible);
  }
};

}  // namespace

Device* make_device() {
  return new MistRecoveryDevice;
}
