require 'rails_helper'
require 'tmpdir'

RSpec.describe PhotoPrivacy do
  # 撮影場所の目印が入った写真を作る（横100・縦60で、「右に90度回して見せる」という向きの情報つき）
  def photo_with_location(dir)
    path = File.join(dir, "photo.jpg")
    MiniMagick.convert { |c| c.size("100x60") << "xc:green" << path }
    gps = [ 1, 1, 2, 2 ].pack("vvvV") + "N\0\0\0" + [ 0 ].pack("V")
    tiff = "II*\0" + [ 8 ].pack("V") + [ 2, 0x0112, 3, 1, 6, 0x8825, 4, 1, 38, 0 ].pack("vvvVVvvVVV") + gps
    exif = "Exif\0\0".b + tiff.b
    jpeg = File.binread(path)
    File.binwrite(path, jpeg[0, 2] + "\xFF\xE1".b + [ exif.bytesize + 2 ].pack("n") + exif + jpeg[2..])
    path
  end

  [ [ StudyLogsImageUploader, StudyLog, :image ], [ ProfileImageUploader, User, :profile_image ] ].each do |uploader, model, name|
    it "#{uploader}は、撮影場所を消し、写真の向きは保つ" do
      Dir.mktmpdir do |dir|
        path = photo_with_location(dir)
        expect(File.binread(path)).to include("Exif\0\0".b)

        saved = Class.new(uploader) do
          self.enable_processing = true
          define_method(:cache_dir) { File.join(dir, "cache") }
        end.new(model.new, name)
        File.open(path) { |file| saved.cache!(file) }

        expect(File.binread(saved.path)).not_to include("Exif\0\0".b)
        expect(MiniMagick::Image.open(saved.path).dimensions).to eq([ 60, 100 ])
      end
    end
  end
end
