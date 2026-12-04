# CONFIG
set :environment, :production
set :public_folder, File.expand_path('public', File.dirname(__FILE__))
enable :static

# HELPERS
helpers do
  # Read a file from public/, or respond with a 404 if it doesn't exist
  def page(*parts)
    path = File.join(settings.public_folder, *parts)
    unless File.file?(path)
      response.headers.delete('Cache-Control')
      halt 404, "<h1>Not Found</h1>"
    end
    File.read(path)
  end
end

# ROUTES
get "/" do
  response.headers['Cache-Control'] = 'public, max-age=300'
  page("/index.html")
end

get "/*" do
  response.headers['Cache-Control'] = 'public, max-age=300'
  page(params[:splat][0] + "/index.html")
end
