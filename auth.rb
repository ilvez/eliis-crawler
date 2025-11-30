require 'playwright'
require 'json'

COOKIES_FILE = 'run/cookies.json'.freeze

def extract_cookies_via_cdp(page)
  cdp = page.context.new_cdp_session(page)
  result = cdp.send_message('Network.getAllCookies')
  result['cookies']
end

def filter_eliis_cookies(cookies)
  cookies.select { |cookie| cookie['domain'].include?('eliis.eu') }
end

def uncheck_optional_cookies(page)
  page.evaluate(<<~JS)
    const statsCheckbox = document.querySelector('#statistics-check');
    if (statsCheckbox && statsCheckbox.checked) statsCheckbox.click();
    const marketingCheckbox = document.querySelector('#marketing-check');
    if (marketingCheckbox && marketingCheckbox.checked) marketingCheckbox.click();
  JS
end

def handle_cookie_consent(page)
  page.wait_for_selector('text=Manage my preferences', timeout: 5000)
  page.click('text=Manage my preferences')
  sleep 0.5
  uncheck_optional_cookies(page)
  sleep 0.3
  page.click('button:has-text("Nõustun"), button:has-text("Accept")')
rescue Playwright::TimeoutError
  puts 'Cookie dialog not found, continuing...'
end

def wait_for_2fa_login(page)
  puts 'Clicking HarID login...'
  page.click('button:has-text("HarID")')

  puts ''
  puts '=' * 50
  puts 'Complete 2FA authentication in the browser.'
  puts 'Waiting for redirect back to eliis.eu/dashboard...'
  puts '=' * 50
  puts ''

  page.wait_for_url('**/dashboard**', timeout: 300_000)
end

def save_cookies(page)
  puts 'Login successful! Extracting cookies...'
  sleep 1

  cookies = extract_cookies_via_cdp(page)
  eliis_cookies = filter_eliis_cookies(cookies)

  File.write(COOKIES_FILE, JSON.pretty_generate(eliis_cookies))
  puts "Saved #{eliis_cookies.size} ELIIS cookies to #{COOKIES_FILE}"

  print_cookie_summary(eliis_cookies)
end

def print_cookie_summary(cookies)
  cookies.each do |cookie|
    expires = cookie['expires'].positive? ? Time.at(cookie['expires']).strftime('%Y-%m-%d') : 'session'
    puts "  - #{cookie['name']} (#{cookie['domain']}, expires: #{expires})"
  end
end

def authenticate(page)
  puts 'Navigating to eliis.eu...'
  page.goto('https://eliis.eu')

  puts 'Handling cookie consent...'
  handle_cookie_consent(page)

  wait_for_2fa_login(page)
  save_cookies(page)
end

def run_auth
  Playwright.create(playwright_cli_executable_path: 'npx playwright') do |playwright|
    browser = playwright.chromium.launch(headless: false, executablePath: '/usr/bin/chromium')
    authenticate(browser.new_context.new_page)
    browser.close
  end
end

run_auth
