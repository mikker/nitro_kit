# Active Storage file uploads

## When to use

Use this pattern when a team-scoped Rails application accepts images that must not become available until server-side inspection and processing finish. It combines Nitro Kit's native `Dropzone` and `ProgressiveImage` contracts with an application-owned `Upload` lifecycle.

Do not use this unchanged for arbitrary documents, executable files, regulated evidence, or media that requires virus scanning, moderation, or private authenticated delivery. Extend the processing gate before broadening the allowlist.

## Composition checklist

Run the page composition checklist in the installed gem's `docs/patterns/composition.md` (`bundle show nitro_kit`) before calling any adapted route finished: the shell owns the gutter and the `h1`, and upload rows use default-treatment Dialog triggers for Remove rather than destructive buttons. Keep `variant: :destructive` on the confirming "Remove file" submit inside the Dialog, never on repeated row triggers. Inspect populated, empty, failed, rejected, and 390px states.

## Install and adapt

1. Install Active Storage, add the `image_processing` gem, and configure a durable service plus a Rails-supported image processor.
2. Copy the migration and merge it with the host application's `Team` and `User` primary-key types.
3. Include `Team::Uploadable` in the host `Team` model.
4. Draw `config/routes/uploads.rb`, copy the controllers, model, jobs, and `UI::Uploads` components, and add Uploads to the application shell.
5. Add `config/recurring/uploads.yml` to Solid Queue's recurring schedule or invoke `UploadBlobCleanupJob` from the host scheduler.
6. Ensure Nitro Kit's Stimulus controllers and `@rails/activestorage` import are registered. The ordinary multipart branch works without JavaScript.
7. Configure Turbo refreshes to morph with scroll preservation in the application layout. Team-scoped upload broadcasts then update lifecycle state while the team-keyed permanent upload form preserves an active selection without carrying it across workspace switches.

The example accepts one JPEG or PNG image up to 10 MB. It deliberately excludes animated and multi-page formats. Keep `Upload::ACCEPTED_CONTENT_TYPES`, `Upload::MAX_BYTES`, Dropzone hints, processing rules, and tests aligned when changing policy.

## Lifecycle and authority

`Uploads::DirectUploadsController` owns the usual Active Storage metadata path before the engine route. It requires the current team and user, rate-limits metadata creation, rejects declared type and byte violations before returning a storage URL, ignores caller metadata, stamps trusted team/user provenance, and returns a two-hour signed ID with the intake-only `file_upload_intake` purpose. Standard Active Storage blob routes reject that purpose. `Upload.receive!` accepts that signed ID or an ordinary multipart upload. The server resolves the blob, locks it, verifies provenance, atomically stamps durable consumption, rejects reuse even after attachment removal, creates the team-owned record, attaches the blob, and queues processing. Client-side `accept` and byte limits are usability hints only.

The multipart branch checks the request tempfile before durable storage. Configure the reverse proxy or application server with a request-body ceiling as well, because Rails must receive a multipart body before controller code can inspect it.

The persisted states are:

- `pending`: attached and queued, but unavailable.
- `processing`: claimed by a processing job.
- `ready`: stored bytes were inspected, analyzed, and a representative variant processed successfully.
- `failed`: rejected by policy or unavailable because processing failed.

`Upload#process!` claims work with a fresh processing token, streams the stored object into an inspection file with a hard 10 MB cutoff, detects media type with Marcel rather than trusting direct-upload metadata, runs Active Storage analysis, checks positive decoded dimensions and a 40-megapixel ceiling, and pre-processes the exact 48, 320, and 640 pixel variants used by this screen before marking the upload ready. Recovery invalidates the token, so a stale worker cannot overwrite a newer attempt. Application features must gate use on `upload.ready?`, not attachment presence, a direct-upload callback, a submitted MIME type, or the browser preview.

Run image processing on a queue with conservative concurrency, memory, disk, and execution-time limits. The byte and pixel checks are application policy, not a substitute for operating-system and processor resource boundaries around hostile decoders.

Only transient `processing_failed` records expose Retry after the five automatic attempts are exhausted, and the total automatic plus manual processing budget is eight attempts. Before that point, the UI says that automatic retry is scheduled. The retry endpoint is separately rate-limited. Deterministic `too_large`, `unsupported_type`, dimension, and pixel-limit failures must be removed and replaced. The job is idempotent: record locking prevents duplicate workers from processing the same ready or in-flight upload.

## Authorization and delivery

Every mutation scopes records through `Current.team.uploads`; a caller-supplied ID never selects across teams. `Uploads::BaseController` also requires `Current.membership` to match both the current user and team, so a merely non-nil or caller-selected team context is insufficient. `Current.user` is recorded as the actor, while later account deletion nullifies that attribution rather than blocking deletion. Adapt `upload_member?` to any stricter host permission policy, then add policy tests for owners, members, former members, and administrators.

Rails representation URLs are signed capability URLs, not team authorization checks. This pattern shows processed images through `ProgressiveImage` and never links to the original blob. For sensitive media, use authenticated proxy controllers, short-lived URLs, a private service, and response headers appropriate to the content. Add malware scanning, moderation, or content-disarm steps before `ready` when the threat model requires them.

## Removal and cleanup

Destroying an `Upload` purges its attachment asynchronously through `has_one_attached`. Direct uploads can still leave unattached blobs when a tab closes, an upload fails, or validation never reaches record creation. `UploadBlobCleanupJob` purges blobs that remain unattached for 24 hours.

That cleanup query is application-wide. Before installing it, confirm that no other workflow intentionally keeps unattached blobs longer than the cutoff. If several workflows share Active Storage, centralize cleanup policy instead of adding competing jobs.

## Failure behavior

Invalid or replayed signed IDs, missing files, and already-attached blobs return a recoverable form alert. Storage, analysis, and image-processing exceptions retry with Active Job backoff and leave a visible `processing_failed` state. Missing records are discarded so removal remains safe while jobs are queued.

Keep storage failures observable. Alert on exhausted `UploadProcessingJob` retries, a rising failed count, unusually old pending/processing records, cleanup failures, and storage capacity. `UploadRepairJob` requeues pending records older than five minutes and processing records older than thirty minutes; tune those windows to the host's largest supported image and queue latency.

## Tests to keep

- Direct signed IDs and ordinary multipart uploads both create exactly one authorized record.
- Blob reuse, invalid signatures, missing context, cross-team IDs, oversized stored bytes, and spoofed content types fail closed.
- Processing transitions through pending, processing, ready, deterministic rejection, transient failure, and retry.
- Duplicate jobs do not process ready or already-processing uploads twice.
- Removal purges asynchronously and queued jobs tolerate a missing record.
- Unattached cleanup honors its age boundary.
- Dropzone retains a labelled native input and multipart fallback; direct-upload progress, removal, errors, submit locking, and Turbo teardown work in a real browser.
- Ready `ProgressiveImage` output has one accessible image; empty, narrow, dark, failed, and long-filename views remain usable.
