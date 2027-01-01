# الشخصية والأنيميشنات — الخطوة 11

المجلد `art/hero` لم يكن موجودًا قبل هذه الخطوة. المصدر المستعمل هو `NewItems/2D Minimal - Character Maker_Godot.zip`. هذا الباك فيه شخصية مركّبة من قطع Sprite2D، وتحريك بـAnimationPlayer؛ ليس Sprite Sheet جاهزًا. حُفظ المصدر المستخرج في `art/hero/source` مع تعديل مسارات الموارد المحلية فقط، وحُفظ الأرشيف الأصلي دون تغيير.

## الموجود في الباك

20 حركة: Idle، Walk، Attack، Skill، Run، Roll، Jump، Jump Attack، Dance، Victory، Defeat، Stun، Dead1، Dead2، Dead3، Double Attack، Fishing_Throwing، Fishing_Idle، Fishing_Real، Fishing_Catch.

لا توجد حركات مخصّصة لباقي حالات الحركة المطلوبة. الربط الحالي:

| الحالة في اللعبة | المصدر المعاد استعماله |
|---|---|
| death | Dead1 كامل، 16 إطار بلا تكرار |
| idle | Idle كامل، يتكرر |
| run | Run كامل، سرعته تتبع سرعة الجري |
| jump | أول 6 إطارات من Jump |
| fall | الإطارات 9 إلى 11 من Jump |
| dash، super_dash | الإطارات 1 إلى 3 من Run، بلون أزرق |
| slide | الإطار 2 من Roll، مع تقليص المظهر فقط لوضعية الانزلاق |
| super_down | الإطار 10 من Jump، بلون أزرق |
| wall_slide | الإطار 6 من Jump |
| ledge_grab | الإطار 5 من Jump |
| climb | أول 6 إطارات من Jump |
| vault | Roll كامل، مدته تتبع مدة Vault |

أرقام الإطارات تبدأ من صفر. البدائل وضعيات مؤقتة وليست حركات parkour أصلية في الباك. الشكل المختار بشعر ولباس غامق؛ لم يُصنع بعد الهود والذراع الروبوتية الزرقاء الخاصة بالتصميم النهائي.

## تعديل الإطارات في Godot

1. افتح `scenes/player.tscn` من FileSystem.
2. اختر `Player → Visual`؛ نوعه الآن AnimatedSprite2D.
3. في Inspector اضغط مورد **Sprite Frames** لفتح لوحة SpriteFrames أسفل المحرّر.
4. اختر اسم الحركة من القائمة اليسرى. حافظ على الأسماء المذكورة أعلاه كي يعمل الربط.
5. لتغيير الإطارات، احذف الإطارات المختارة ثم اضغط **Add frames from a sprite sheet**، واختر الصورة من `art/hero/frames`.
6. كل إطار 128×128، وكل صورة صف واحد. اضبط Vertical على 1 وHorizontal حسب الجدول التالي، ثم اختر الخانات المطلوبة واضغط Add.
7. اضبط FPS وLoop، وعاين بزر التشغيل في لوحة SpriteFrames. احفظ بـCtrl+S.

| الصورة | Horizontal | FPS تقريبي |
|---|---:|---:|
| idle.png | 30 | 16.36 |
| run.png | 6 | القيمة الدقيقة محفوظة في manifest.json والمورد |
| jump.png | 15 | القيمة الدقيقة محفوظة في manifest.json والمورد |
| roll.png | 10 | القيمة الدقيقة محفوظة في manifest.json والمورد |

المورد المشترك هو `art/hero/hero_frames.tres`. تعديل إطار فيه يؤثر على الشخصية في جميع ساحات التجربة. لا تغيّر CollisionShape2D لتعديل المظهر: الحجم القائم بقي 32×56، وحجم الانزلاق بقي كما كان. السكريبت `scripts/hero_visual.gd` يقرأ حالات الحركة فقط ولا يغيّر السرعة أو موضع اللاعب أو التصادم.

أداة `tools/bake_hero.gd` تعيد تصدير Idle/Run/Jump/Roll من الباك باستعمال محرّك الرسم في Godot. شغّلها مع `--path . --script res://tools/bake_hero.gd` دون `--headless`؛ لا حاجة لتشغيلها عند فتح المشروع على حاسوب آخر لأن الصور المصدّرة محفوظة في Git.

## التجربة

- F5 للساحة الأساسية: الوقوف، الجري في الجهتين، القفز والسقوط.
- Shift للـDash، E للشحن ثم الإفلات لـSuper Dash، C للـSlide، و↓ أو S للانحناء فوق الأرض، وS في الهواء لـSuper Down.
- افتح `wall_jump_test.tscn` ثم F6 لاختبار Wall Slide.
- افتح `ledge_test.tscn` ثم F6 لاختبار التعلّق والتسلّق.
- افتح `vault_test.tscn` ثم F6 لاختبار Vault.
- تأكد أن أثر الـDash الثاني يأخذ شكل الشخصية، وأن تغيير الاتجاه يقلب المظهر دون تغيير التصادم.

## NewItems على حاسوب آخر

المجلد `NewItems` داخل جذر مستودع اللعبة يحتوي الأرشيفات الـ27 كاملة، حوالي 171 MB، مع `inventory.json` لتوثيق الأحجام وبصمات الملفات. ملف `.gdignore` يمنع Godot من محاولة استيراد الأرشيفات؛ لا يمنع Git من حفظها. لا يلزم فك جميع الباكات لتشغيل اللعبة.

بعد حفظ Commit، استعمل **Push origin** في GitHub Desktop لرفع التغييرات. على الحاسوب الآخر: Clone للمستودع، ثم Import لملف `project.godot` في Godot. ملفات التشغيل والأصول تستعمل مسارات `res://` داخل المشروع، دون الاعتماد على مجلد Desktop الأصلي.
