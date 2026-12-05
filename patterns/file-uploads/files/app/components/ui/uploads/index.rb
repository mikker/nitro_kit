# frozen_string_literal: true

module UI
  module Uploads
    class Index < Base
      def initialize(
        uploads:,
        notice: nil,
        alert: nil,
        direct_upload: true,
        stream: nil,
        context_key: "preview",
        shell: {}
      )
        @uploads = uploads
        @notice = notice
        @alert = alert
        @direct_upload = direct_upload
        @stream = stream
        @context_key = context_key
        @shell = shell
      end

      def view_template
        turbo_stream_from(@stream, :uploads) if @stream
        render Page.new(**@shell) do
          Flex(dir: :col, gap: 6, align: :stretch) do
            PageHeader(
              title: "Workspace images",
              description: "Upload JPEG or PNG images. Processing finishes before an image becomes available.",
              level: 2
            )
            render_notice
            render_upload_form
            render_uploads
          end
        end
      end

      private
        def render_notice
          message, variant = @alert ? [ @alert, :destructive ] : [ @notice, :success ]
          return unless message

          Alert(variant:) { |alert| alert.title(message) }
        end

        def render_upload_form
          SettingsSection(
            title: "Upload an image",
            description: "Images stay private until server-side inspection succeeds.",
            id: "workspace-image-upload-#{@context_key}",
            data: { turbo_permanent: true, ui: "upload-form" }
          ) do |section|
            section.form do
              form_with(
                scope: :upload,
                url: uploads_path,
                builder: NitroKit::FormBuilder,
                multipart: true
              ) do |form|
                form.group do
                  form.dropzone(
                    :file,
                    label: "Choose an image",
                    description: "One JPEG or PNG image, no larger than 10 MB.",
                    presentation: :minimal,
                    accept: Upload::ACCEPTED_CONTENT_TYPES.join(","),
                    max_bytes: Upload::MAX_BYTES,
                    direct_upload: @direct_upload,
                    required: true
                  )
                  Flex(dir: :row, justify: :end) do
                    form.submit("Upload image", data: { turbo_submits_with: "Queuing image…" })
                  end
                end
              end
            end
          end
        end

        def render_uploads
          DataSection(
            title: "Recent uploads",
            description: "Pending and processing files remain unavailable until server-side inspection succeeds."
          ) do |section|
            if @uploads.empty?
              section.empty_state NitroKit::EmptyState.new(
                title: "No images uploaded",
                description: "Choose an image above to create the first upload.",
                variant: :borderless,
                level: 3
              ) do |empty|
                empty.icon NitroKit::Icon.new(:image)
              end
            else
              section.table NitroKit::Table.new(data: { ui: "upload-table" }) do |table|
                render_table(table)
              end
            end
          end
        end

        def render_table(table)
          table.caption("Workspace image uploads", data: { ui: "upload-caption" })
          table.thead do
            table.tr do
              table.th("Image")
              table.th("Size", data: { ui: "upload-optional-column" })
              table.th("Uploaded by", data: { ui: "upload-optional-column" })
              table.th("Status")
              table.th("Actions")
            end
          end
          table.tbody do
            @uploads.each { |upload| render_upload(table, upload) }
          end
        end

        def render_upload(table, upload)
          table.tr(
            aria: { busy: upload.processing? ? true : nil },
            data: { upload_state: upload.status }
          ) do
            table.th(scope: :row, data: { ui: "upload-identity-cell" }) { render_identity(upload) }
            table.td(formatted_size(upload.byte_size), data: { ui: "upload-optional-column" })
            table.td(upload.user&.name || "Former member", data: { ui: "upload-optional-column" })
            table.td(data: { ui: "upload-status-cell" }) do
              div(
                role: "status",
                aria: {
                  live: "polite",
                  atomic: "true",
                  label: "#{upload.filename} status"
                }
              ) do
                Badge(status_label(upload), color: status_color(upload), size: :sm)
              end
            end
            table.td(data: { ui: "upload-actions-cell" }) { render_actions(upload) }
          end
        end

        def render_identity(upload)
          Flex(dir: :row, align: :center, gap: 3, data: { ui: "upload-identity" }) do
            if upload.ready?
              ProgressiveImage(
                attachment: upload.file,
                alt: "Preview of #{upload.filename}",
                size: :sm,
                data: { ui: "upload-thumbnail" }
              )
            else
              span(data: { ui: "upload-placeholder" }) { Icon(:image) }
            end
            div do
              span(data: { ui: "upload-filename" }) { upload.filename }
              small(data: { ui: "upload-failure" }) { upload.failure_message } if upload.failed?
            end
          end
        end

        def render_actions(upload)
          Flex(dir: :row, gap: 2, justify: :end, wrap: :wrap, data: { ui: "upload-actions" }) do
            if upload.retryable?
              ButtonTo(
                "Retry",
                href: upload_retry_path(upload),
                method: :post,
                label: "Retry #{upload.filename}",
                size: :sm,
                variant: :primary
              )
            end
            Dialog(id: "remove_upload_#{upload.id}") do |dialog|
              dialog.trigger("Remove", label: "Remove #{upload.filename}", size: :sm, variant: :destructive)
              dialog.panel(title: "Remove #{upload.filename}?", description: "This permanently removes the uploaded file.") do
                Flex(dir: :row, gap: 2, justify: :end, wrap: :wrap) do
                  Button("Cancel", html: { command: "close", commandfor: "#{dialog.id}-panel" })
                  ButtonTo("Remove file", href: upload_path(upload), method: :delete, variant: :destructive)
                end
              end
            end
          end
        end
    end
  end
end
