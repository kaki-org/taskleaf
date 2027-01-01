# frozen_string_literal: true

class ApplicationMailer < ActionMailer::Base
  default from: ENV['MAIL_FROM'].presence || 'taskleaf@example.com'
  layout 'mailer'
end
