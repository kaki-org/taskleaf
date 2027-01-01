# frozen_string_literal: true

class TaskMailer < ApplicationMailer
  def creation_email(task)
    @task = task
    mail(
      subject: I18n.t('task_created_subject'),
      to: @task.user.email
    )
  end
end
