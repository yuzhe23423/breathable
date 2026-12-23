class_name BakeCache
extends RefCounted
## Keeps meshes that take seconds to work out (a site's ground) on disk between runs, in `user://baked/`, one file per
## thing. A file carries the key it was made for, a digest of everything the result depends on (settings and the code
## that makes it), so a changed setting or script is worked out afresh and the old file replaced. A missing, damaged or
## unwritable file only costs the time to make the thing again.
##
## A file holds the digest of its key (`DIGEST` bytes), how many bytes the value takes (8 bytes) and those bytes, compressed.
##
## Usage:
##   var key := BakeCache.key([tuning["world"]], ["res://src/world/terrain.gd"])
##   var baked: Variant = BakeCache.fetch("ground-home", key)
##   if baked == null:
##       baked = ...
##       BakeCache.store("ground-home", key, baked)

## Part of every key; raise it when the stored layout changes.
const VERSION := 1
const DIGEST := 32
const HEAD := DIGEST + 8

## Share of the machine's threads that `for_each` works on.
const THREAD_SHARE := 0.5
## How long the main thread sleeps between two looks at the work, in milliseconds.
const WAIT_MS := 5

## Called with how much of the work is done (0..1), again and again, while `for_each` keeps the main thread waiting; the
## loading cover draws itself in it.
static var while_waiting := Callable()

## When false nothing is read or written (tests that time or compare the making itself).
static var enabled := true
## Where the files are; tests keep theirs elsewhere.
static var folder := "user://baked/"


## Runs `job(index)` for every index below `count` on the worker threads and waits for all of it. Calls of script functions
## hold each other up when many threads make them, so half the threads finish as soon as all would, and leave the rest of
## the machine free.
static func for_each(count: int, job: Callable) -> void:
	var threads := maxi(2, int(OS.get_processor_count() * THREAD_SHARE))
	var group := WorkerThreadPool.add_group_task(job, count, threads, true)
	if while_waiting.is_valid() and OS.get_thread_caller_id() == OS.get_main_thread_id():
		while not WorkerThreadPool.is_group_task_completed(group):
			while_waiting.call(float(WorkerThreadPool.get_group_processed_element_count(group)) / count)
			OS.delay_msec(WAIT_MS)
	WorkerThreadPool.wait_for_group_task_completion(group)


## A digest of the plain values `parts` and the scripts at `code_paths`: of their text, or in an exported game, which has
## none, of the compiled files in its place.
static func key(parts: Array, code_paths: Array[String]) -> String:
	var text := var_to_str([VERSION, Engine.get_version_info()["string"], parts])
	for path in code_paths:
		var code := (load(path) as GDScript).source_code
		text += code if code != "" else FileAccess.get_sha256(path.get_basename() + ".gdc")
	return text.sha256_text()


## What `store` kept as `id` under `made_for`, or null.
static func fetch(id: String, made_for: String) -> Variant:
	if not enabled:
		return null
	var file := FileAccess.open(folder + id + ".bin", FileAccess.READ)
	if file == null or file.get_length() <= HEAD or file.get_buffer(DIGEST) != made_for.sha256_buffer():
		return null
	var size := file.get_64()
	var bytes := file.get_buffer(file.get_length() - HEAD).decompress(size, FileAccess.COMPRESSION_ZSTD)
	return bytes_to_var(bytes) if bytes.size() == size else null


## Keeps `value` (arrays, dictionaries, packed arrays) as `id` for `made_for`, in place of what was there. Written under
## another name first, so a run that is cut short or a full disk leaves what was there as it is.
static func store(id: String, made_for: String, value: Variant) -> void:
	if not enabled:
		return
	DirAccess.make_dir_recursive_absolute(folder)
	var part := "%s%s.%d-%d.part" % [folder, id, OS.get_process_id(), OS.get_thread_caller_id()]
	var file := FileAccess.open(part, FileAccess.WRITE)
	if file == null:
		return
	var bytes := var_to_bytes(value)
	var packed := bytes.compress(FileAccess.COMPRESSION_ZSTD)
	file.store_buffer(made_for.sha256_buffer())
	file.store_64(bytes.size())
	file.store_buffer(packed)
	file.close()
	# On a full disk the last bytes go missing only when the file is closed.
	if FileAccess.get_size(part) == HEAD + packed.size():
		DirAccess.rename_absolute(part, folder + id + ".bin")
	else:
		DirAccess.remove_absolute(part)
