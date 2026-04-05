class ApplicationController < ActionController::API
  before_action :lookup_session

  private

  def lookup_session
    header = request.headers['Authorization']
    token = header.split(' ').last if header

    decoded = JsonWebToken.decode(token)

    if decoded.nil?
      @session = nil
      return
    end
    @session = Session.find_by(jti: decoded[:jti])
  end
end