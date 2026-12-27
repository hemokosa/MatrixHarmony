// ============================================================
// Matrix Harmony - 12: 音色と音階
// ============================================================
// 最初に MatrixHarmonyLib.scd を評価しておくこと。
//
// ウィリアム・セサレス(William A. Sethares)の考え方に沿った実験。
// 協和する音程は音色によって変わる。倍音列(音色)と音程列(音階)を
// 組にして選ぶと、12平均律や純正律の外にも協和をつくれる。
// https://sethares.engr.wisc.edu/xenpre.html
// https://sethares.engr.wisc.edu/consemi.html(実験の多くはこの論文による)
// https://arxiv.org/abs/2601.08074(elastic overtones)
// ============================================================

m.boot;

~out = m.matrix;
~out.play;


// ===== 二つの部分音だけの音色 =====

// 部分音が 1 と 1.86 だけの音色。r を 2(オクターブ)と 1.86(長7度)で聴きくらべる
// 計算上の不協和度は、オクターブより長7度のほうがずっと低い
(
r = 1.86;
m.roughness(500 * ([1, 1.86] *.x [1, r]), [1, 1, 1, 1]).round(0.001).postln;
m.send(~out, \base, 500,
	\farray, ([1, 1.86] *.x [1, r]) ++ (0 ! 60),
	\aarray, ([1, 1, 1, 1] / 8) ++ (0 ! 60),
	\parray, m.panC(64));
)

// 1074 セント(1.86倍)は部分音が重なる鋭い谷、590 セントは部分音の間隔が広いためにできる浅い谷
m.dissCurve([1, 1.86]).plot;
m.valleys(m.dissCurve([1, 1.86]));


// ===== 音色から音階をつくる =====

// 不協和曲線。横軸は2音の間隔(セント)、縦軸は不協和度。谷が協和する音程
m.dissCurve(m.harm(8)).plot;
m.dissCurve(m.snap(m.harm(8), 10)).plot;

// 谷の位置(セント)
m.valleys(m.dissCurve(m.harm(8)));                 // 整数倍音: 316, 386, 498, 702 など純正律の音程が並ぶ
m.valleys(m.dissCurve(m.snap(m.harm(8), 10)));     // 10平均律に移した倍音: 1022(浅い谷)以外は120の倍数
m.valleys(m.dissCurve(m.stretch(8, 2.1), range: 1400));             // 伸ばした倍音: 1200 でなく 1284 に谷ができる
m.valleys(m.dissCurve([1, 2.758, 5.406, 8.936], range: 2000));     // 金属棒: 1200 に谷がない

// 整数倍音を、谷の音程でつくった和音で鳴らす
(
var scale = m.valleys(m.dissCurve(m.harm(8)));
r = 2 ** ((([0] ++ scale).scramble.keep(8).sort) / 1200);
m.send(~out, \base, 110,
	\farray, m.harm(8) *.x r,
	\aarray, m.ampInv(8, 8),
	\parray, m.panR(64));
)

// 金属棒の音色 x 金属棒の谷(4倍音 x 16音 = 64本)
(
var bar = [1, 2.758, 5.406, 8.936];
var scale = [0] ++ m.valleys(m.dissCurve(bar, range: 2000));
r = 2 ** (scale / 1200);
r = (r ++ (r * r.last)).keep(16);
m.send(~out, \base, 110,
	\farray, bar *.x r,
	\aarray, m.ampInv(4, 16),
	\parray, m.panR(64));
)


// ===== 10平均律の和音を、二つの音色で聴きくらべる =====

// k = 10平均律に移した倍音列、r = 10平均律の和音(0, 360, 720, 1200 ... セント)
(
k = m.snap(m.harm(8), 10);
r = 2 ** ([0, 3, 6, 10, 13, 16, 20, 23] / 10);
"harm: %  snap: %".format(
	m.roughness(110 * (m.harm(8) *.x r), m.ampInv(8, 8)).round(0.001),
	m.roughness(110 * (k *.x r), m.ampInv(8, 8)).round(0.001)).postln;
)

// 整数倍音
m.send(~out, \base, 110, \farray, m.harm(8) *.x r, \aarray, m.ampInv(8, 8), \parray, m.panC(64));

// 10平均律の倍音
m.send(~out, \base, 110, \farray, k *.x r, \aarray, m.ampInv(8, 8), \parray, m.panC(64));

// セサレスが10平均律のために選んだ音色(7倍音)。整数倍音に近いとは限らない
// 添字を 0, 1, 2 と変えて聴きくらべる
(
var timbres = [
	[0, 10, 17, 20, 25, 28, 30],
	[0, 7, 16, 21, 24, 28, 37],
	[0, 7, 13, 17, 23, 28, 30]
];
k = 2 ** (timbres[0] / 10);
(m.valleys(m.dissCurve(k)) / 120).round(0.01).postln;   // 谷の位置(10平均律のステップ)
m.send(~out, \base, 110,
	\farray, (k *.x r) ++ (0 ! 8),
	\aarray, m.ampInv(7, 8) ++ (0 ! 8),
	\parray, m.panC(64));
)

// n を書き換えて、いろいろな平均律を試す
(
var n = 11;
var chord = m.snap(2 ** ([0, 4, 7, 12, 16, 19, 24, 28] / 12), n);
m.send(~out, \base, 110,
	\farray, m.snap(m.harm(8), n) *.x chord,
	\aarray, m.ampInv(8, 8),
	\parray, m.panC(64));
)


// ===== 擬似オクターブ =====

// 倍音も音程も同じ割合で伸ばす。octave を 1.9 から 2.2 くらいまで変えてみる
(
var octave = 2.1;
m.send(~out, \base, 110,
	\farray, m.stretch(8, octave) *.x (octave ** ([0, 4, 7, 12, 16, 19, 24, 28] / 12)),
	\aarray, m.ampInv(8, 8),
	\parray, m.panC(64));
)

// 音程だけを伸ばす。倍音は整数のまま
(
var octave = 2.1;
m.send(~out, \base, 110,
	\farray, m.harm(8) *.x (octave ** ([0, 4, 7, 12, 16, 19, 24, 28] / 12)),
	\aarray, m.ampInv(8, 8),
	\parray, m.panC(64));
)


// ===== elastic overtones: 5度が合うようにオクターブを決める =====

// 12平均律では、5度の第2倍音と基音の第3倍音が約2セントずれる。
// Hernandez らの elastic overtones は、オクターブを約1.9726倍(1176セント)に縮め、
// その間を等間隔の倍音で埋めて、このずれをなくす
m.degen(m.harm(4) *.x (2 ** ([0, 7] / 12)));                      // [ ] 縮退なし
m.degen(m.elastic(4) *.x (1.9725786270914 ** ([0, 7] / 12)));     // [ [ 4, 3 ] ] 第3倍音と、5度の第2倍音

// 添字を 0, 1, 2, 3 と変えて、四つの組を聴きくらべる。長三和音は chord を入れ替える
(
var o = 1.9725786270914;
var chord = [0, 7, 12, 19, 24, 31, 36, 43] / 12;       // 5度とオクターブ
// var chord = [0, 4, 7, 12, 16, 19, 24, 28] / 12;     // 長三和音
var pairs = [
	[m.harm(8), 2],                   // 整数倍音 x 12平均律
	[m.elastic(8, o), o],             // elastic overtones
	[m.stretch(8, o), o],             // 一様に縮めた倍音。5度のずれは残る
	[m.snap(m.harm(8), 12), 2]        // 12平均律に移した倍音。オクターブは2倍のまま
];
#k, r = pairs[0];
r = r ** chord;
m.roughness(110 * (k *.x r), m.ampInv(8, 8)).round(0.001).postln;
m.send(~out, \base, 110, \farray, k *.x r, \aarray, m.ampInv(8, 8), \parray, m.panC(64));
)

// 合わせたい倍音の組を選び、オクターブを逆算する
// 条件: n等分した音階の step 番目の音の第a倍音 = 基音の第b倍音
// 残るずれが0に近ければ解がある。12等分の短3度(a = 5, b = 6, step = 3)のように、解がない組もある
(
var n = 17, step = 10, a = 2, b = 3;
var gap = { |o|
	var e = m.elastic(b, o);
	(e[a - 1] * (o ** (step / n)) / e[b - 1]).ratiomidi * 100
};
var octaves = (15000..30000) / 10000;
var o = octaves[octaves.collect { |v| gap.(v).abs }.minIndex];
"octave: %  (% cents)  gap: % cents".format(o, (o.ratiomidi * 100).round(0.1), gap.(o).round(0.01)).postln;
k = m.elastic(8, o);
r = o ** ([0, step, n, n + step] / n);
m.send(~out, \base, 110,
	\farray, (k *.x r) ++ (0 ! 32),
	\aarray, m.ampInv(8, 4) ++ (0 ! 32),
	\parray, m.panC(64));
)

// 19等分では、5度(11番目)と長3度(6番目)の解がほとんど同じになる
// オクターブを約1.9倍にすると、長三和音の両方の音程がほぼ合う
(
var o = 1.9;
k = m.elastic(8, o);
r = o ** ([0, 6, 11, 19, 25, 30, 38, 44] / 19);
"fifth: % cents  third: % cents".format(
	((k[1] * r[2] / k[2]).ratiomidi * 100).round(0.01),
	((k[3] * r[1] / k[4]).ratiomidi * 100).round(0.01)).postln;
m.send(~out, \base, 110, \farray, k *.x r, \aarray, m.ampInv(8, 8), \parray, m.panC(64));
)


// ===== 適応調律: 和音が音色に合う位置へ動く =====

m.adapt(m.harm(8), 2 ** ([0, 4, 7] / 12)).ratiomidi * 100;               // 386 と 702 セント付近(純正律)
m.adapt(m.snap(m.harm(8), 10), 2 ** ([0, 4, 7] / 12)).ratiomidi * 100;   // 360 と 720 セント付近(10平均律)

p.fadeTime = 0;
~out = m.interp;

// 12平均律の長三和音から、20秒かけて10平均律の音色に合う和音へ
(
var before = 2 ** ([0, 4, 7] / 12), after;
k = m.snap(m.harm(8), 10);
after = m.adapt(k, before);
m.send(~out, \dur, 20, \base1, 110, \base2, 110,
	\farray1, k *.x ([1, 2, 4] *.x before).keep(8),
	\farray2, k *.x ([1, 2, 4] *.x after).keep(8),
	\aarray1, m.ampInv(8, 8), \aarray2, m.ampInv(8, 8),
	\parray1, m.panC(64), \parray2, m.panC(64));
)


// ===== 音色と音階を一緒に動かす =====

// 整数倍音の純正律 → 音色だけ10平均律 → 音階も10平均律 → 純正律へ戻る
(
var just = ([1, 2, 4] *.x m.majorTriad).keep(8);
var ten = m.snap(just, 10);
var specs = [
	[m.harm(8), just],
	[m.snap(m.harm(8), 10), just],
	[m.snap(m.harm(8), 10), ten],
	[m.harm(8), just]
].collect { |pair|
	(base: 110, farray: pair[0] *.x pair[1], aarray: m.ampInv(8, 8), parray: m.panC(64))
};
specs.do { |s| m.roughness(110 * s[\farray], s[\aarray]).round(0.001).postln };
x = m.interpSeq(~out, specs, 8, 10);
x.play;
)
x.stop;


// ===== もつれた和音の不協和度 =====

// 周波数は同じまま、振幅の配り方だけで不協和度が変わる
(
var freqs = m.harm(8) *.x (2 ** ([0, 1, 2, 3, 4, 5, 6, 7] / 12));
[m.ampInv(8, 8), m.ampSparse(64, 0.3), m.ampDiag(8)].do { |amps|
	"entanglement: %  roughness: %".format(
		m.entanglement(amps).round(0.001),
		m.roughness(110 * freqs, amps).round(0.001)).postln;
};
)

// --- 終了 ---
~out.stop;
m.finish;
