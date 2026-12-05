# frozen_string_literal: true

module Projects
  class ArchivalsController < ApplicationController
    before_action :set_project

    def create
      @project.archive!
      redirect_to @project, status: :see_other, notice: "Project archived"
    end

    def destroy
      @project.restore!
      redirect_to @project, status: :see_other, notice: "Project restored"
    end

    private

    def set_project
      @project = Current.team.projects.find(params[:project_id])
    end
  end
end
