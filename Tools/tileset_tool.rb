require 'fileutils'

# Minimal RGSS stubs so standalone Ruby can unmarshal and re-marshal Tilesets.rxdata
module RPG
  class Tileset
    attr_accessor :id, :name, :tileset_name, :autotile_names
    attr_accessor :passages, :priorities, :terrain_tags
  end
end

class Table
  def initialize(x, y = 1, z = 1)
    @dim = 1 + (y > 1 ? 1 : 0) + (z > 1 ? 1 : 0)
    @xsize, @ysize, @zsize = x, y, z
    @data = Array.new(x * y * z, 0)
  end

  def _dump(limit)
    [@dim, @xsize, @ysize, @zsize, @xsize * @ysize * @zsize].pack('LLLLL') + @data.pack('S*')
  end

  def self._load(s)
    dim, x, y, z, size = s[0, 20].unpack('LLLLL')
    t = new(x, y, z)
    t.instance_variable_set(:@data, s[20, size * 2].unpack('S*'))
    t
  end
end

RXDATA_FILE = 'Data/Tilesets.rxdata'
SPLIT_DIR   = 'Data/Tilesets_Split'

case ARGV[0]
when '--split'
  unless File.exist?(RXDATA_FILE)
    abort "Error: #{RXDATA_FILE} not found."
  end

  FileUtils.mkdir_p(SPLIT_DIR)
  expected_files = []

  tilesets = File.open(RXDATA_FILE, 'rb') { |f| Marshal.load(f) }
  tilesets.each_with_index do |tileset, index|
    next if tileset.nil? # Index 0 is always nil in RMXP

    safe_name = tileset.name.gsub(/[^0-9A-Za-z.\-]/, '_')
    filename  = format('%03d_%s.rxdata', index, safe_name)
    filepath  = File.join(SPLIT_DIR, filename)
    expected_files << filepath

    new_bytes = Marshal.dump(tileset)
    # Only write if the file doesn't exist or its contents actually changed
    if !File.exist?(filepath) || File.binread(filepath) != new_bytes
      File.binwrite(filepath, new_bytes)
      puts "Updated #{filepath}"
    end
  end

  # Remove leftover files if a tileset was deleted or renamed in RMXP
  Dir.glob(File.join(SPLIT_DIR, '*.rxdata')).each do |existing|
    unless expected_files.include?(existing)
      File.delete(existing)
      puts "Removed #{existing}"
    end
  end

  puts "Split complete (#{tilesets.compact.size} tilesets)."

when '--combine'
  unless Dir.exist?(SPLIT_DIR)
    abort "Error: #{SPLIT_DIR} directory not found."
  end

  tilesets = [nil]
  Dir.glob(File.join(SPLIT_DIR, '*.rxdata')).sort.each do |filepath|
    tileset = File.open(filepath, 'rb') { |f| Marshal.load(f) }
    tilesets[tileset.id] = tileset
  end

  new_bytes = Marshal.dump(tilesets)
  if !File.exist?(RXDATA_FILE) || File.binread(RXDATA_FILE) != new_bytes
    File.binwrite(RXDATA_FILE, new_bytes)
    puts "Rebuilt #{RXDATA_FILE} with #{tilesets.compact.size} tilesets."
  else
    puts "#{RXDATA_FILE} is already up to date."
  end

else
  puts 'Usage: ruby tools/tileset_tool.rb [--split | --combine]'
end
