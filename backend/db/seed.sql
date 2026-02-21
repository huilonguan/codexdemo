INSERT INTO activity_types (name, category, icon, sort_order) VALUES
('篮球','球类','basketball',1),('足球','球类','football',2),('羽毛球','球类','badminton',3),('乒乓球','球类','table_tennis',4),('网球','球类','tennis',5),
('台球','球类','billiards',6),('排球','球类','volleyball',7),('棒球','球类','baseball',8),('门球','球类','gateball',9),('保龄球','球类','bowling',10),
('跑步','户外','running',11),('夜跑','户外','night_run',12),('骑行','户外','cycling',13),('徒步','户外','hiking',14),('登山','户外','mountaineering',15),
('飞盘','户外','frisbee',16),('露营','户外','camping',17),('定向越野','户外','orienteering',18),('滑板','户外','skateboard',19),('轮滑','户外','roller_skating',20),
('综合健身','健身','fitness',21),('力量训练','健身','strength',22),('瑜伽','健身','yoga',23),('普拉提','健身','pilates',24),('HIIT','健身','hiit',25),
('动感单车','健身','spinning',26),('有氧操','健身','aerobics',27),('核心训练','健身','core',28),('拉伸恢复','健身','stretch',29),('体态训练','健身','posture',30),
('游泳','水上','swimming',31),('划船机','水上','rowing_machine',32),('皮划艇','水上','kayak',33),('桨板','水上','sup',34),('水中有氧','水上','water_aerobics',35),
('跳绳','其他运动','jump_rope',36),('舞蹈','其他运动','dance',37),('攀岩','其他运动','climbing',38),('搏击训练','其他运动','combat_training',39),('射箭','其他运动','archery',40),
('武术','其他运动','martial_arts',41),('太极','其他运动','tai_chi',42),('上自习','学习兴趣','study',43),('读书会','学习兴趣','book_club',44),('英语角','学习兴趣','english_corner',45),
('编程学习','学习兴趣','coding',46),('桌游','学习兴趣','board_game',47),('线下观赛','学习兴趣','watch_party',48),('摄影采风','学习兴趣','photography',49),('乐器练习','学习兴趣','instrument',50)
ON CONFLICT (name) DO NOTHING;
