# Protocol Zero

لعبة 2D بمنظور جانبي، مبنية بـGodot 4 وGDScript. النسخة الحالية نموذج تجريبي للحركة والقتال، وليست اللعبة النهائية.

## البدء في حاسوب آخر

1. في GitHub Desktop، استعمل **Clone repository** للمستودع `tmechkira/PROTOCOL_ZERO`.
2. افتح Godot Project Manager، ثم **Import** واختر `project.godot` من المجلد المستنسخ.
3. استعمل Godot 4؛ آخر نسخة اجتازت الاختبارات هي **4.8 stable** مع Compatibility renderer.
4. انتظر استيراد الأصول، ثم **F5** لتشغيل الساحة الرئيسية.
5. لتجربة المسدس: افتح `scenes/pistol_test.tscn` ثم **F6**.
6. لتجربة البندقية افتح `scenes/rifle_test.tscn` وشغّل بـ **F6** واضغط **Q** مرتين.

الأصول المستعملة موجودة في `art/hero`. جميع الأرشيفات الأصلية الـ27 محفوظة في `NewItems` داخل المستودع، بحجم إجمالي حوالي 171 MB. لا تحتاج لفك جميع الأرشيفات كي تعمل اللعبة. مجلد `.godot` يتولد تلقائيًا على الحاسوب الجديد.

## مواصلة العمل مع Codex

افتح مجلد المشروع في Codex وأرسل:

> اقرأ AGENTS.md وdocs/CODEX_HANDOFF.md وdocs/TESTING.md، ثم افحص المشروع. تكلّم معي بالدارجة، وحافظ على الحركات الحالية. آخر خطوة هي البندقية، انتظر نتيجة تجربتي قبل الانتقال لميزة أخرى. نفّذ جزءًا واحدًا فقط، شغّل الاختبارات واللعبة، واحفظ Commit محلي ثم انتظر.

## ملفات التسليم

- [تعليمات Codex](AGENTS.md)
- [حالة المشروع وما بقي](docs/CODEX_HANDOFF.md)
- [التشغيل والاختبارات](docs/TESTING.md)
- [إعدادات الحركة](docs/movement_tuning.md)
- [الشخصية والأنيميشنات](docs/hero_animations.md)
- [صحة الإنسان والقلوب](docs/health_hud.md)
- [السيف العادي](docs/sword_combat.md)
- [المسدس](docs/pistol.md)
- [البندقية](docs/rifle.md)

**مهم للنقل:** الـCommit المحلي لا يظهر على الحاسوب الآخر حتى تعمل **Push origin** في GitHub Desktop. ثم استعمل Fetch/Pull أو Clone هناك. ملفات التسليم الجديدة تحتاج الرفع أيضًا.
