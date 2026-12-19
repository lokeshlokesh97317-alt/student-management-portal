
#!/data/data/com.termux/files/usr/bin/ruby

require 'cgi'
require 'json'
require 'fileutils'

cgi = CGI.new

DATA_FILE = '/data/data/com.termux/files/usr/var/student_portal.json'

FileUtils.mkdir_p(File.dirname(DATA_FILE))

def load_students
  if File.exist?(DATA_FILE)
    JSON.parse(File.read(DATA_FILE))
  else
    []
  end
rescue
  []
end

def save_students(students)
  File.write(DATA_FILE, JSON.pretty_generate(students))
end

def esc(value)
  CGI.escapeHTML(value.to_s)
end

def page_header(title)
  <<~HTML
  <!DOCTYPE html>
  <html>
  <head>
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>#{esc(title)}</title>
    <style>
      * { box-sizing: border-box; }
      body {
        margin: 0;
        font-family: Arial, sans-serif;
        background: #f1f5f9;
        color: #263449;
      }
      header {
        background: linear-gradient(120deg,#4338ca,#9333ea);
        color: white;
        padding: 22px 15px;
        text-align: center;
      }
      header h2 { margin: 0 0 6px; }
      nav {
        background: #1e293b;
        padding: 12px 8px;
        display: flex;
        flex-wrap: wrap;
        justify-content: center;
        gap: 7px;
      }
      nav a {
        color: white;
        text-decoration: none;
        padding: 9px 11px;
        border-radius: 7px;
        background: #334155;
        font-size: 13px;
      }
      nav a:hover { background: #7c3aed; }
      main {
        max-width: 950px;
        margin: 22px auto;
        padding: 0 13px;
      }
      .card {
        background: white;
        padding: 20px;
        margin-bottom: 18px;
        border-radius: 13px;
        box-shadow: 0 3px 12px #00000010;
      }
      .stats {
        display: grid;
        grid-template-columns: repeat(auto-fit,minmax(135px,1fr));
        gap: 12px;
      }
      .stat {
        padding: 20px;
        border-radius: 12px;
        color: white;
        background: linear-gradient(135deg,#2563eb,#7c3aed);
      }
      .stat h2 { margin: 8px 0 0; }
      label {
        display: block;
        margin-top: 13px;
        font-weight: bold;
      }
      input, select {
        width: 100%;
        padding: 12px;
        margin-top: 6px;
        border: 1px solid #cbd5e1;
        border-radius: 7px;
        font-size: 15px;
      }
      button {
        border: 0;
        background: #6d28d9;
        color: white;
        padding: 12px 19px;
        margin-top: 17px;
        border-radius: 7px;
        font-size: 15px;
        cursor: pointer;
      }
      .danger { background: #dc2626; margin: 3px; }
      .success { color: #15803d; }
      .error { color: #dc2626; }
      .table-wrap { overflow-x: auto; }
      table {
        border-collapse: collapse;
        width: 100%;
        min-width: 500px;
      }
      th, td {
        padding: 12px;
        border-bottom: 1px solid #e2e8f0;
        text-align: left;
      }
      th { background: #ede9fe; color: #4c1d95; }
      .login {
        max-width: 420px;
        margin: 55px auto;
      }
      footer {
        text-align: center;
        color: #64748b;
        padding: 22px;
      }
    </style>
  </head>
  <body>
  <header>
    <h2>🎓 Student Management Portal</h2>
    <p>Smart College Administration System</p>
  </header>
  HTML
end

def navigation
  <<~HTML
    <nav>
      <a href="?page=dashboard">Dashboard</a>
      <a href="?page=add">Add Student</a>
      <a href="?page=students">View Students</a>
      <a href="?page=attendance">Attendance</a>
      <a href="?page=results">Marks & Results</a>
      <a href="?page=login">Logout</a>
    </nav>
  HTML
end

students = load_students

def student_options(students)
  students.map do |s|
    "<option value='#{esc(s['id'])}'>#{esc(s['id'])} - #{esc(s['name'])}</option>"
  end.join
end

def student_table(students)
  if students.empty?
    return '<p>No student records found.</p>'
  end

  rows = students.map do |s|
    <<~HTML
      <tr>
        <td>#{esc(s['id'])}</td>
        <td>#{esc(s['name'])}</td>
        <td>#{esc(s['email'])}</td>
        <td>#{esc(s['department'])}</td>
        <td>
          <form method="post">
            <input type="hidden" name="action" value="delete">
            <input type="hidden" name="student_id" value="#{esc(s['id'])}">
            <input type="hidden" name="page" value="students">
            <button class="danger" type="submit">Delete</button>
          </form>
        </td>
      </tr>
    HTML
  end.join

  <<~HTML
    <div class="table-wrap">
    <table>
      <tr>
        <th>ID</th><th>Name</th><th>Email</th>
        <th>Department</th><th>Action</th>
      </tr>
      #{rows}
    </table>
    </div>
  HTML
end

def render_page(title, content)
  page_header(title) +
    navigation +
    "<main>#{content}</main>" +
    "<footer>Student Management Portal | Ruby CGI Project</footer></body></html>"
end

param = ->(name) { cgi.params[name]&.first.to_s }

action = param.call('action')
page = param.call('page')
message = ''

# Handle form submissions
case action
when 'login'
  if param.call('username') == 'admin' &&
     param.call('password') == 'admin123'
    page = 'dashboard'
  else
    page = 'login'
    message = '<p class="error">Invalid username or password.</p>'
  end

when 'add_student'
  id = param.call('id').strip
  name = param.call('name').strip

  if id.empty? || name.empty?
    message = '<p class="error">Student ID and name are required.</p>'
    page = 'add'
  elsif students.any? { |s| s['id'] == id }
    message = '<p class="error">Student ID already exists.</p>'
    page = 'add'
  else
    students << {
      'id' => id,
      'name' => name,
      'email' => param.call('email'),
      'phone' => param.call('phone'),
      'department' => param.call('department'),
      'year' => param.call('year'),
      'attendance' => 'Not Marked',
      'marks' => {}
    }
    save_students(students)
    message = '<p class="success">Student registered successfully!</p>'
    page = 'students'
  end

when 'delete'
  id = param.call('student_id')
  students.reject! { |s| s['id'] == id }
  save_students(students)
  message = '<p class="success">Student deleted.</p>'
  page = 'students'

when 'attendance'
  id = param.call('student_id')
  student = students.find { |s| s['id'] == id }

  if student
    student['attendance'] = param.call('status')
    save_students(students)
    message = '<p class="success">Attendance saved successfully!</p>'
  else
    message = '<p class="error">Please register the student first.</p>'
  end
  page = 'attendance'

when 'marks'
  id = param.call('student_id')
  student = students.find { |s| s['id'] == id }
  score = param.call('marks').to_i

  if student && !param.call('subject').strip.empty? &&
     param.call('marks').match?(/\A\d{1,3}\z/) && score <= 100
    student['marks'] ||= {}
    student['marks'][param.call('subject')] = score
    save_students(students)
    message = '<p class="success">Marks saved successfully!</p>'
  else
    message = '<p class="error">Check student, subject and marks (0–100).</p>'
  end
  page = 'results'
end

content = case page

when 'dashboard'
  <<~HTML
    <h2>📊 Dashboard</h2>
    #{message}
    <div class="stats">
      <div class="stat">Total Students<h2>#{students.length}</h2></div>
      <div class="stat">Departments<h2>#{students.map { |s| s['department'] }.uniq.length}</h2></div>
      <div class="stat">Present Today<h2>#{students.count { |s| s['attendance'] == 'Present' }}</h2></div>
    </div>
    <div class="card">
      <h3>Welcome, Administrator!</h3>
      <p>Manage student registration, attendance and academic results.</p>
    </div>
  HTML

when 'add'
  <<~HTML
    <div class="card">
      <h2>➕ Register New Student</h2>
      #{message}
      <form method="post">
        <input type="hidden" name="action" value="add_student">
        <label>Student ID</label>
        <input name="id" placeholder="Example: 101" required>
        <label>Student Name</label>
        <input name="name" placeholder="Enter full name" required>
        <label>Email</label>
        <input type="email" name="email" placeholder="student@gmail.com">
        <label>Phone Number</label>
        <input name="phone" type="tel" placeholder="Phone number">
        <label>Department</label>
        <select name="department">
          <option>CSE</option>
          <option>CSE-AI</option>
          <option>CSE-DS</option>
          <option>ECE</option>
          <option>EEE</option>
          <option>Mechanical</option>
          <option>Civil</option>
        </select>
        <label>Academic Year</label>
        <select name="year">
          <option>1st Year</option>
          <option>2nd Year</option>
          <option>3rd Year</option>
          <option>4th Year</option>
        </select>
        <button type="submit">Register Student</button>
      </form>
    </div>
  HTML

when 'students'
  <<~HTML
    <div class="card">
      <h2>👨‍🎓 Student Records</h2>
      #{message}
      <input id="search" placeholder="Search student by name or ID..."
             oninput="filterStudents()">
      #{student_table(students)}
    </div>
    <script>
      function filterStudents() {
        let value = document.getElementById('search').value.toLowerCase();
        document.querySelectorAll('table tr').forEach((row, i) => {
          if (i > 0) row.style.display =
            row.innerText.toLowerCase().includes(value) ? '' : 'none';
        });
      }
    </script>
  HTML

when 'attendance'
  <<~HTML
    <div class="card">
      <h2>📋 Attendance Management</h2>
      #{message}
      <form method="post">
        <input type="hidden" name="action" value="attendance">
        <label>Select Student</label>
        <select name="student_id" required>
          #{student_options(students)}
        </select>
        <label>Attendance Status</label>
        <select name="status">
          <option>Present</option>
          <option>Absent</option>
        </select>
        <button type="submit">Save Attendance</button>
      </form>
    </div>
    <div class="card">
      <h3>Attendance Records</h3>
      <div class="table-wrap">
      <table>
        <tr><th>Student</th><th>Status</th></tr>
        #{students.map { |s| "<tr><td>#{esc(s['name'])}</td><td>#{esc(s['attendance'])}</td></tr>" }.join}
      </table>
      </div>
    </div>
  HTML

when 'results'
  <<~HTML
    <div class="card">
      <h2>🏆 Marks & Results</h2>
      #{message}
      <form method="post">
        <input type="hidden" name="action" value="marks">
        <label>Select Student</label>
        <select name="student_id" required>
          #{student_options(students)}
        </select>
        <label>Subject</label>
        <input name="subject" placeholder="Example: Ruby Programming" required>
        <label>Marks (out of 100)</label>
        <input type="number" name="marks" min="0" max="100" required>
        <button type="submit">Save Marks</button>
      </form>
    </div>
    <div class="card">
      <h3>Student Results</h3>
      <div class="table-wrap">
      <table>
        <tr><th>Student</th><th>Subject</th><th>Marks</th></tr>
        #{students.flat_map { |s|
          (s['marks'] || {}).map { |subject, score|
            "<tr><td>#{esc(s['name'])}</td><td>#{esc(subject)}</td><td>#{esc(score)}</td></tr>"
          }
        }.join}
      </table>
      </div>
    </div>
  HTML

else
  <<~HTML
    <div class="login card">
      <h2>🔐 Admin Login</h2>
      #{message}
      <form method="post">
        <input type="hidden" name="action" value="login">
        <label>Username</label>
        <input name="username" placeholder="Enter username" required>
        <label>Password</label>
        <input type="password" name="password" placeholder="Enter password" required>
        <button type="submit">Login to Portal</button>
      </form>
      <p><b>Demo username:</b> admin</p>
      <p><b>Demo password:</b> admin123</p>
    </div>
  HTML
end

puts cgi.out('type' => 'text/html; charset=utf-8') {
  if page == 'login' || page.empty?
    page_header('Admin Login') + "<main>#{content}</main></body></html>"
  else
    render_page(page.capitalize, content)
  end
}
