# Gate Wan build policy

During phases 1-8, build and test only Android.

Keep code for Windows, Linux, macOS, and iOS in the project, but do not build
or run those targets until the final phase.

This avoids large per-platform bug batches before the final release build.
