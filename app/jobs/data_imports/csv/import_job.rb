class DataImports::Csv::ImportJob < DataImports::BaseJob
  include DataImports::Csv::AccountLocale
  include DataImports::ImportJob
end
