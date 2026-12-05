# frozen_string_literal: true

class ProjectsController < ApplicationController
  PER_PAGE = 12

  before_action :set_project, only: %i[show edit update destroy]

  def index
    @filter = Project::Filter.new(filter_params)
    projects = @filter.apply(Current.team.projects.with_details.reverse_chronologically)
    @pagy = Pagy::Offset.new(
      count: projects.count,
      page: params.fetch(:page, 1),
      limit: PER_PAGE
    )
    @projects = projects.offset(@pagy.offset).limit(@pagy.limit)
  end

  def show
    @events = @project.events.includes(:actor).reverse_chronologically
  end

  def new
    @project = Current.team.projects.build
  end

  def create
    @project = Current.team.projects.build(
      project_params.merge(creator: Current.user)
    )

    if @project.save
      @project.record_event!("created")
      redirect_to @project, status: :see_other, notice: "Project created"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @project.update(project_params)
      @project.record_event!("updated")
      redirect_to @project, status: :see_other, notice: "Project updated"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @project.destroy!
    redirect_to projects_path, status: :see_other, notice: "Project deleted"
  end

  private

  def set_project
    @project = Current.team.projects.with_details.find(params[:id])
  end

  def project_params
    params.expect(project: %i[name description])
  end

  def filter_params
    params.fetch(:filter, {}).permit(:query, :state)
  end
end
