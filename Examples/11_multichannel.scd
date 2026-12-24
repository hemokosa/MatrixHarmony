// ============================================================
// Matrix Harmony - 11: 多チャンネル
// ============================================================
// 最初に MatrixHarmonyLib.scd を評価しておくこと。
//
// パン位置 -1..1 の意味:
//   2ch      左から右
//   3ch以上  円周を時計回りに一周(0 = 正面、-1 と 1 = 背面)
// 下のコードは、チャンネル数を変えてもそのまま動く。
// ============================================================

// 第2引数がチャンネル数。機材がなければ 2 に書き換えて試す。
// サーバーが起動中なら、先に Server.default.quit を評価する。
m.boot(1, 8);


// ===== スピーカーの確認 =====

// 番号順に1台ずつ鳴らす。0番が正面のすぐ左で、時計回りに進む
(
~check = m.matrix;
~check.play;
x = TaskProxy.new;
x.source = {
	m.channels.do { |i|
		"speaker %".format(i).postln;
		m.send(~check, \base, 440, \level, 0.3,
			\farray, m.harm(64),
			\aarray, [1] ++ (0!63),
			\parray, m.panAt(i!64));
		1.wait;
	};
	~check.stop;
};
x.play;
)
x.stop;

// 出力メーターを開く
Server.default.meter;


// ===== 音色と和声を空間に分ける =====

~out = m.matrix;
~out.play;

// 音ごとにスピーカーを分ける(和声が空間に広がる)
m.send(~out, \base, 100,
	\farray, m.harm(8) *.x m.intv(8, m.perfect4),
	\aarray, m.ampInv(8, 8),
	\parray, 1!8 *.x m.panAt((0..7)));

// 倍音ごとにスピーカーを分ける(音色が空間に広がる)
m.send(~out, \base, 100,
	\farray, m.harm(8) *.x m.intv(8, m.perfect4),
	\aarray, m.ampInv(8, 8),
	\parray, m.panAt((0..7)) *.x (1!8));


// ===== 空間での干渉 =====

// 重なる周波数の二つの成分が、かならず別々のスピーカーから出る。
// 信号の上では打ち消さず、空気中で干渉する。歩いて聴く場所を変えてみる
m.send(~out, \base, 200,
	\farray, m.harm(8) *.x m.intv(8, m.perfect5),
	\aarray, m.ampFlat(64),
	\parray, 1!8 *.x m.panAt((0..7)));


// ===== 回転 =====

// パン位置に2を足すと、3ch以上では円周を一周する。
// 2ch では範囲外になるので使わない
p.fadeTime = 0;
~out = m.interp;

(
var freqs = m.harm(8) *.x m.intv(8, m.perfect5);
var pos = 1!8 *.x m.panAt((0..7));
if(m.channels > 2) {
	m.send(~out, \dur, 20, \base1, 100, \base2, 100,
		\farray1, freqs, \farray2, freqs,
		\aarray1, m.ampInv(8, 8), \aarray2, m.ampInv(8, 8),
		\parray1, pos, \parray2, pos + 2);
}
)

// --- 終了 ---
~out.stop;
m.finish;


// ============================================================
// 円周以外のスピーカー配置
// ============================================================

// m.place を差し替えると、すべてのシンセの出力が変わる。
// 例: 横一列。-1 が左端、1 が右端
(
m.place = { |self, sig, pos, level=1|
	var n = self.channels;
	PanAz.ar(n, sig, (pos + 1) * (n - 1) / n, level, 2, 0)
};
m.panAt = { |self, speakers| speakers % self.channels / (self.channels - 1) * 2 - 1 };
)

// 元に戻すには MatrixHarmonyLib.scd を評価しなおし、シンセを定義しなおす
