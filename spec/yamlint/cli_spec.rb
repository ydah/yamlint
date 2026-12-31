# frozen_string_literal: true

RSpec.describe Yamlint::Cli do
  describe '#run' do
    context 'with version command' do
      it 'outputs version' do
        cli = described_class.new(['version'])
        expect { cli.run }.to output(/yamlint \d+\.\d+\.\d+/).to_stdout
      end

      it 'returns exit code 0' do
        cli = described_class.new(['version'])
        expect(cli.run).to eq(0)
      end
    end

    context 'with help command' do
      it 'outputs help text' do
        cli = described_class.new(['help'])
        expect { cli.run }.to output(/Usage:/).to_stdout
      end

      it 'returns exit code 0' do
        cli = described_class.new(['help'])
        expect(cli.run).to eq(0)
      end
    end

    context 'with lint command' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'lints files and returns 0 for no problems' do
        file = File.join(tmpdir, 'test.yaml')
        File.write(file, "key: value\n")

        cli = described_class.new(['lint', file])
        expect(cli.run).to eq(0)
      end

      it 'returns 1 when problems found' do
        file = File.join(tmpdir, 'test.yaml')
        File.write(file, "key: value   \n")

        cli = described_class.new(['lint', file])
        expect(cli.run).to eq(1)
      end
    end

    context 'with format command' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'lists changes without writing when --dry-run follows format' do
        file = File.join(tmpdir, 'test.yaml')
        original = "key: value   \n"
        File.write(file, original)

        cli = described_class.new(['format', '--dry-run', file])
        expect { cli.run }.to output("Would fix 1 file(s):\n  #{file}\n").to_stdout
        expect(File.read(file)).to eq(original)
      end

      it 'previews earlier paths and treats --dry-run after -- as a filename' do
        Dir.chdir(tmpdir) do
          original = "key: value   \n"
          File.write('file.yaml', original)
          File.write('--dry-run', original)

          cli = described_class.new(%w[format file.yaml --dry-run -- --dry-run])
          expect { cli.run }.to output("Would fix 2 file(s):\n  --dry-run\n  file.yaml\n").to_stdout
          expect([File.read('file.yaml'), File.read('--dry-run')]).to eq([original, original])
        end
      end

      it 'keeps an option-like filename from selecting the whole directory' do
        Dir.chdir(tmpdir) do
          original = "key: value   \n"
          File.write('-s', original)
          File.write('other.yml', original)

          described_class.new(%w[format -s]).run
          expect(File.read('-s')).to eq("key: value\n")
          expect(File.read('other.yml')).to eq(original)
        end
      end

      it 'formats files and returns 0' do
        file = File.join(tmpdir, 'test.yaml')
        File.write(file, "key: value   \n")

        cli = described_class.new(['format', file])
        aggregate_failures do
          expect(cli.run).to eq(0)
          expect(File.read(file)).to eq("key: value\n")
        end
      end
    end

    context 'with file path as first argument' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'treats as lint command' do
        file = File.join(tmpdir, 'test.yaml')
        File.write(file, "key: value\n")

        cli = described_class.new([file])
        expect(cli.run).to eq(0)
      end
    end

    context 'with config option' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'loads specified config file' do
        config_file = File.join(tmpdir, '.yamllint')
        File.write(config_file, "extends: relaxed\n")

        yaml_file = File.join(tmpdir, 'test.yaml')
        File.write(yaml_file, "key: value   \n")

        cli = described_class.new(['-c', config_file, yaml_file])
        expect(cli.run).to eq(0)
      end
    end
  end
end
