# frozen_string_literal: true

module Api
  module V1
    class TasksController < BaseController
      rescue_from ActiveRecord::RecordNotFound, with: :record_not_found
      # image には Active Storage の署名付き ID を渡す。改ざんや誤った文字列は例外になる
      rescue_from ActiveSupport::MessageVerifier::InvalidSignature, with: :invalid_image

      def show
        render json: current_user.tasks.find(params.expect(:id))
      end

      def update
        task = current_user.tasks.find(params.expect(:id))
        if task.update(task_params) # attributes: の指定を削除
          render json: task
        else
          render json: { errors: task.errors.full_messages }, status: :bad_request
        end
      end

      def destroy
        task = current_user.tasks.find(params.expect(:id))
        task.destroy!
        render json: task
      end

      private

      def task_params
        params.expect(task: %i[name description image])
      end

      def invalid_image
        render json: { error: 'Invalid image' }, status: :bad_request
      end

      def record_not_found
        render json: { error: 'Task not found' }, status: :not_found
      end
    end
  end
end
