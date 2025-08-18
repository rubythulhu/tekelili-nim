##[
  Minimal libgit2 bindings - just what we need!
  
  No nimterop, no dependencies, just clean C bindings.
]##

{.passL: gorge("pkg-config --libs libgit2").}
{.passL: "-Wl,-rpath,/opt/homebrew/lib".}
{.pragma: libgit2, cdecl, importc.}

type
  GitIndexTime* = object
    seconds*: int32
    nanoseconds*: uint32
  
  GitRepository* = ptr object
  GitIndex* = ptr object
  GitOid* = array[20, uint8]
  
  GitIndexEntry* = object
    ctime*: GitIndexTime
    mtime*: GitIndexTime
    dev*: uint32
    ino*: uint32
    mode*: uint32
    uid*: uint32
    gid*: uint32
    file_size*: uint32
    id*: GitOid
    flags*: uint16
    flags_extended*: uint16
    path*: cstring
  
  GitStrArray* = object
    strings*: ptr cstring
    count*: csize_t
  
  GitResult* = cint
  GitFilemode* = uint32

# Error codes
const
  GIT_OK* = 0
  GIT_ERROR* = -1
  GIT_ENOTFOUND* = -3
  GIT_EEXISTS* = -4

# Core functions we need
proc git_libgit2_init*(): cint {.libgit2.}
proc git_libgit2_shutdown*() {.libgit2.}

# Repository operations
proc git_repository_open*(repo: ptr GitRepository, path: cstring): GitResult {.libgit2.}
proc git_repository_free*(repo: GitRepository) {.libgit2.}
proc git_repository_index*(index: ptr GitIndex, repo: GitRepository): GitResult {.libgit2.}

# Index operations  
proc git_index_entrycount*(index: GitIndex): csize_t {.libgit2.}
proc git_index_get_byindex*(index: GitIndex, n: csize_t): ptr GitIndexEntry {.libgit2.}
proc git_index_free*(index: GitIndex) {.libgit2.}

# Index entry access - path is directly accessible as entry.path

# Status/ignore operations
proc git_ignore_path_is_ignored*(ignored: ptr cint, repo: GitRepository, path: cstring): GitResult {.libgit2.}

# Status operations for untracked files
type
  GitStatusFlags* = uint32
  GitStatusCb* = proc(path: cstring, flags: GitStatusFlags, payload: pointer): cint {.cdecl.}
  
  GitStatusOptions* = object
    version*: cuint
    show*: uint32
    flags*: uint32
    pathspec*: GitStrArray

const
  GIT_STATUS_WT_NEW* = 1 shl 7  # Correct flag for untracked files
  GIT_STATUS_INCLUDE_UNTRACKED* = 1 shl 0
  GIT_STATUS_INCLUDE_IGNORED* = 1 shl 1
  GIT_STATUS_INCLUDE_UNMODIFIED* = 1 shl 2

proc git_status_foreach*(repo: GitRepository, callback: GitStatusCb, payload: pointer): GitResult {.libgit2.}
proc git_status_foreach_ext*(repo: GitRepository, opts: ptr GitStatusOptions, callback: GitStatusCb, payload: pointer): GitResult {.libgit2.}

# String array operations
proc git_strarray_free*(array: ptr GitStrArray) {.libgit2.}

# Error handling
proc git_error_last*(): ptr object {.libgit2.}

# Initialize libgit2 when module loads
var libgit2Initialized = false

proc ensureInit*() =
  if not libgit2Initialized:
    discard git_libgit2_init()
    libgit2Initialized = true