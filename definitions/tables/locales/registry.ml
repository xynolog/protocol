open Xynolog_protocol_schema
open Xynolog_protocol.Tables.Locales_registry

let v =
  Author.table "locales" "registry" ~stamp
    {
      comment =
        "The languages Xynolog supports. A person reads the interface in one \
         of them, and a resource is written in one of them; the two are chosen \
         independently, from this one list. `code` is the language's code, \
         which names its translation files and its place in a URL. \
         `nativeName` is what the language calls itself: it is what a person \
         chooses from, whatever language the interface is in. `englishName` is \
         what a model is told a text is written in. A tag that says more than \
         a code (`en-US`) names one of them as \
         definitions/tables/locales/tag_cases.ml says. Every language here has \
         a translation file in the TypeScript SDK's React UI, which holds none \
         for a language this list does not name. @xynolog/core generates its \
         table from this one.";
      locales =
        [
          { code = "ar"; native_name = "العربية"; english_name = "Arabic" };
          { code = "bn"; native_name = "বাংলা"; english_name = "Bengali" };
          { code = "cs"; native_name = "Čeština"; english_name = "Czech" };
          { code = "da"; native_name = "Dansk"; english_name = "Danish" };
          { code = "de"; native_name = "Deutsch"; english_name = "German" };
          { code = "el"; native_name = "Ελληνικά"; english_name = "Greek" };
          { code = "en"; native_name = "English"; english_name = "English" };
          { code = "es"; native_name = "Español"; english_name = "Spanish" };
          { code = "fa"; native_name = "فارسی"; english_name = "Persian" };
          { code = "fi"; native_name = "Suomi"; english_name = "Finnish" };
          { code = "fr"; native_name = "Français"; english_name = "French" };
          { code = "he"; native_name = "עברית"; english_name = "Hebrew" };
          { code = "hi"; native_name = "हिन्दी"; english_name = "Hindi" };
          {
            code = "id";
            native_name = "Bahasa Indonesia";
            english_name = "Indonesian";
          };
          { code = "it"; native_name = "Italiano"; english_name = "Italian" };
          { code = "ja"; native_name = "日本語"; english_name = "Japanese" };
          { code = "ko"; native_name = "한국어"; english_name = "Korean" };
          { code = "ms"; native_name = "Bahasa Melayu"; english_name = "Malay" };
          { code = "nl"; native_name = "Nederlands"; english_name = "Dutch" };
          { code = "no"; native_name = "Norsk"; english_name = "Norwegian" };
          { code = "pl"; native_name = "Polski"; english_name = "Polish" };
          {
            code = "pt";
            native_name = "Português";
            english_name = "Portuguese";
          };
          { code = "ro"; native_name = "Română"; english_name = "Romanian" };
          { code = "sv"; native_name = "Svenska"; english_name = "Swedish" };
          { code = "th"; native_name = "ไทย"; english_name = "Thai" };
          { code = "tr"; native_name = "Türkçe"; english_name = "Turkish" };
          {
            code = "uk";
            native_name = "Українська";
            english_name = "Ukrainian";
          };
          {
            code = "vi";
            native_name = "Tiếng Việt";
            english_name = "Vietnamese";
          };
          { code = "zh"; native_name = "中文"; english_name = "Chinese" };
        ];
    }
