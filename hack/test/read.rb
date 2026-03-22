require "csv"
data = CSV.read("/tmp/data.csv", headers: true)
puts "Ruby: read #{data.length} rows from CSV written by PyPy"
puts "x\tsin\tcos"
data.first(5).each { |r| puts r.fields.join("\t") }
puts "..."
data[-3..].each { |r| puts r.fields.join("\t") }
