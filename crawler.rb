require 'json'
require 'net/http'
require 'uri'
require 'fileutils'

COOKIES_FILE = 'run/cookies.json'.freeze
DOWNLOADS_DIR = 'downloads'.freeze
API_BASE = 'https://api.eliis.eu/api'.freeze

def load_cookies
  JSON.parse(File.read(COOKIES_FILE))
end

def get_csrf_token(cookies)
  csrf_cookie = cookies.find { |c| c['name'] == 'eliis_csrf' }
  raise 'eliis_csrf cookie not found' unless csrf_cookie

  csrf_cookie['value']
end

def api_request(path, csrf_token)
  uri = URI("#{API_BASE}#{path}")
  http = Net::HTTP.new(uri.host, uri.port)
  http.use_ssl = true

  request = Net::HTTP::Get.new(uri)
  request['Cookie'] = "eliis_csrf=#{csrf_token}"
  request['Accept'] = 'application/json'

  response = http.request(request)
  raise "API error #{response.code}: #{response.body}" unless response.code == '200'

  JSON.parse(response.body)
end

def fetch_init_data(csrf_token)
  api_request('/common/init', csrf_token)
end

def fetch_guardian_feed(kindergarten_id, child_id, csrf_token, date: nil)
  date ||= Time.now.strftime('%Y-%m-%d')
  path = "/kindergartens/#{kindergarten_id}/children/#{child_id}/guardian-feed?page=1&date=#{date}"
  api_request(path, csrf_token)
end

def download_image(url, dest_path)
  return if File.exist?(dest_path)

  uri = URI(url)
  http = Net::HTTP.new(uri.host, uri.port)
  http.use_ssl = true

  response = http.request(Net::HTTP::Get.new(uri))
  raise "Download error #{response.code}" unless response.code == '200'

  File.binwrite(dest_path, response.body)
end

def extract_images_from_diary(diary)
  images = []
  diary['texts']&.each do |text|
    text['images']&.each do |image|
      images << { name: image['name'], url: image['url'], mime_type: image['mime_type'] }
    end
  end
  images
end

def extract_images_from_feed(feed_data)
  feed_data['data'].each_with_object({}) do |day, images_by_date|
    images = day['diaries']&.flat_map { |diary| extract_images_from_diary(diary) } || []
    images_by_date[day['date']] = images if images.any?
  end
end

def image_extension(mime_type)
  mime_type&.split('/')&.last || 'jpg'
end

def download_single_image(image, date_dir)
  dest_path = File.join(date_dir, "#{image[:name]}.#{image_extension(image[:mime_type])}")

  if File.exist?(dest_path)
    print '.'
    0
  else
    print 'D'
    download_image(image[:url], dest_path)
    1
  end
end

def download_images_for_date(date, images, child_dir)
  date_dir = File.join(child_dir, date)
  FileUtils.mkdir_p(date_dir)
  images.sum { |image| download_single_image(image, date_dir) }
end

def process_child(child, csrf_token)
  child_id = child['id']
  first_name = child['fname']
  kindergarten_id = child['kindergarten_id']

  puts "\nProcessing child: #{child['name']} (ID: #{child_id})"

  child_dir = File.join(DOWNLOADS_DIR, first_name)
  FileUtils.mkdir_p(child_dir)

  fetch_all_images(kindergarten_id, child_id, csrf_token, child_dir, first_name)
end

def fetch_feed_dates(feed)
  feed['data']&.map { |d| d['date'] }&.compact || []
end

def process_feed_images(feed, child_dir)
  extract_images_from_feed(feed).sum do |date, images|
    download_images_for_date(date, images, child_dir)
  end
end

def fetch_next_feed(kindergarten_id, child_id, csrf_token, current_date)
  puts "\nFetching from date: #{current_date || 'today'}: "
  fetch_guardian_feed(kindergarten_id, child_id, csrf_token, date: current_date)
end

def crawl_feed_loop(kindergarten_id, child_id, csrf_token, child_dir)
  total_images = 0
  current_date = nil

  loop do
    feed = fetch_next_feed(kindergarten_id, child_id, csrf_token, current_date)
    dates_in_feed = fetch_feed_dates(feed)
    break if dates_in_feed.empty? || dates_in_feed.min == current_date

    total_images += process_feed_images(feed, child_dir)
    current_date = dates_in_feed.min
    sleep 0.5
  end

  total_images
end

def fetch_all_images(kindergarten_id, child_id, csrf_token, child_dir, first_name)
  total = crawl_feed_loop(kindergarten_id, child_id, csrf_token, child_dir)
  puts "\n  Downloaded #{total} new images for #{first_name}"
end

def load_session
  puts 'Loading cookies...'
  cookies = load_cookies
  get_csrf_token(cookies)
end

def run_crawler
  csrf_token = load_session

  puts 'Fetching user data...'
  children = fetch_init_data(csrf_token)['children'] || []

  return puts 'No children found' if children.empty?

  children.each { |child| process_child(child, csrf_token) }
  puts "\nDone!"
end

run_crawler
