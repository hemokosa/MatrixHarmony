// ============================================================
// Matrix Harmony - 13: スペクトルのピアノ
// ============================================================
// 最初に MatrixHarmonyLib.scd を評価しておくこと。
//
// スペクトル楽派のピアノ書法から着想した、打鍵と共鳴の実験。
// ここまでの和音は鳴りつづけるが、ここでは打って、消えていく。
//
// Marilyn Nonken, The Spectral Piano (Cambridge University Press, 2014)
// https://doi.org/10.1017/CBO9781139088152
// (第6章 Hugues Dufourt, "Spectral music and its pianistic expression")
// ============================================================

m.boot;


// ===== 打鍵と減衰 =====

// 高い線ほど早く消える。decay は 110 Hz の線が60 dB減るまでの秒数
m.strike(110, m.string(8), m.ampInv(8, 1), 12);
m.strike(110, m.string(8), m.ampInv(8, 1), 1);

// b は弦の硬さ。大きくすると上の倍音が高くずれ、鐘や金属棒に近づく
m.strike(110, m.string(8, 0), m.ampInv(8, 1), 12);
m.strike(110, m.string(8, 0.01), m.ampInv(8, 1), 12);


// ===== 倍音を鍵盤で弾く =====

// 音程列にも倍音列を使う。k = 弦の倍音、r = 12平均律の鍵盤に移した倍音列
(
k = m.string(8);
r = m.snap(m.harm(8), 12);
m.strike(55, k *.x r, m.ampInv(8, 8), 20);
)

// 分散和音から同時打鍵へ。どこで和音が一つの音色に溶けるか
(
x = fork {
	12.do { |i|
		r.do { |q, j|
			m.strike(55, k * q, m.ampInv(8, 1) / (j + 1) / 2, 6);
			(0.4 * (0.65 ** i)).wait;
		};
		1.5.wait;
	}
};
)
x.stop;

// 鍵盤の細かさを変える。添字 0: 倍音のまま、1: 12平均律、2: 四分音
(
var rows = [m.harm(8), m.snap(m.harm(8), 12), m.snap(m.harm(8), 24)];
m.strike(55, k *.x rows[0], m.ampInv(8, 8), 20);
)


// ===== 押さえただけの鍵を鳴らす =====

// 低い音を短く打ち、音を出さずに押さえた4つの鍵の共鳴だけを残す
// keys を [13, 18, 23, 27] に変えると、共鳴はほとんど消える
(
var keys = [12, 19, 24, 28];
var struck = 110 * m.string(8);
var held = 110 * (m.string(8) *.x (2 ** (keys / 12)));
var ring = m.sympathy(struck, m.ampInv(8, 1), held);
"resonance: %".format(ring.collect(_.abs).squared.sum.sqrt.round(0.001)).postln;
m.strike(1, struck, m.ampInv(8, 1), 0.4);
m.strike(1, held, ring * 0.5, 15);
)

// どの鍵がよく応えるか。左が鍵(半音)、右が共鳴の大きさ
(
var struck = 110 * m.string(8);
(0..24).collect { |key|
	var ring = m.sympathy(struck, m.ampInv(8, 1), struck * (2 ** (key / 12)));
	[key, ring.collect(_.abs).squared.sum.sqrt.round(0.001)]
}.sort { |a, b| a[1] > b[1] }.do(_.postln);
)


// ===== 弦の硬さと調律 =====

// 倍音が伸びた弦では、協和するオクターブも1200セントより広くなる
m.valleys(m.dissCurve(m.string(8), m.ampInv(8, 1)));
m.adapt(m.string(8, 0.002), 2 ** ([0, 7, 12] / 12)).ratiomidi * 100;

// 硬い弦の和音。添字 0: 12平均律のまま、1: 弦に合わせて広げた調律
(
var string = m.string(8, 0.002), plain = 2 ** ([0, 7, 12] / 12);
var tunings = [plain, m.adapt(string, plain)];
m.strike(110, string *.x tunings[0], m.ampInv(8, 3), 15);
)


// ===== 四分音ずれた鍵 =====

// グリゼーの Vortex temporum は、ピアノの4つの鍵を四分音下げる
// どの鍵を下げるかはここで決めたもので、作品の調律を写してはいない
(
var low = [1, 3, 4, 6];
var keys = [0, 3, 6, 9, 12, 15, 18, 21].collect { |key, j|
	if(low.includes(j)) { key - 0.5 } { key }
};
x = fork {
	inf.do { |i|
		var speed = 0.5 - (0.5 * cos(i / 64 * 2pi));     // 64音で一回り、速くなって戻る
		m.strike(220, m.string(8) * (2 ** (keys.wrapAt(i) / 12)),
			m.ampInv(8, 1) / 3, 3, (i / 8 * 2pi).sin);
		(0.35 * (0.25 ** speed)).wait;
	}
};
)
x.stop;


// ===== 狂っていく残響 =====

// 同じ和音のこだまが、返ってくるたびに少しずつずれる
(
var chord = m.string(8) *.x m.snap(m.harm(8), 12);
x = fork {
	10.do { |i|
		m.strike(110, m.detune(chord, i * 0.8, 110), m.ampInv(8, 8) * (0.8 ** i), 5, m.panR(64));
		0.8.wait;
	}
};
)
x.stop;


// ===== ペダルを踏んだままの変容 =====

// 倍音の和音から変調の和音へ、32回の打鍵で少しずつ移る。前の響きは残ったまま重なる
// 変調の和音は、搬送波 1 に 0.618 の整数倍を足し引きした側帯波
(
var harmonic = m.harm(8) / 2;
var modulated = (1 + ((-3 .. 4) * 0.618)).abs.sort;
x = fork {
	33.do { |i|
		var t = i / 32;
		var chord = m.snap((harmonic ** (1 - t)) * (modulated ** t), 24);
		m.strike(110, m.string(8, 0.0004 + (0.005 * t)) *.x chord, m.ampInv(8, 8) / 1.5, 10, m.panR(64));
		1.2.wait;
	}
};
)
x.stop;


// ===== 緊張を往復する和声 =====

// 直前の和音との不協和度を候補ごとに計算し、低い側と高い側をゆっくり往復する
(
var chord = m.string(8) *.x m.snap(m.harm(4), 12), amps = m.ampInv(8, 4);
var hz = { |root| 110 * (2 ** (root / 12)) * chord };
var past = [0];
x = fork {
	inf.do { |i|
		var tension = 0.5 - (0.5 * cos(i / 16 * 2pi));   // 16和音で一回り
		var next = (-12 .. 12).reject { |c| past.includes(c) };
		var rough = next.collect { |c| m.roughness(hz.(past.last) ++ hz.(c), amps ++ amps) };
		var root = next[rough.order[(tension * (next.size - 1)).round.asInteger]];
		past = (past ++ root).keep(-5);
		m.strike(1, hz.(root), amps / 1.5, 12);
		2.wait;
	}
};
)
x.stop;


// ===== 打鍵に応える持続音 =====

// 鳴りつづける8つの弦(m.matrix)を響板に見立てる
// 打鍵のたびに、共鳴した線だけが浮かび上がる
p.fadeTime = 3;
~out = m.matrix;
~out.play;

(
var held = 55 * (m.string(8) *.x m.snap(m.harm(8), 12));
x = fork {
	loop {
		var struck = 110 * (2 ** ([0, 3, 5, 7, 10, 12].choose / 12)) * m.string(8);
		m.strike(1, struck, m.ampInv(8, 1) / 2, 2);
		m.send(~out, \base, 1, \farray, held,
			\aarray, m.sympathy(struck, m.ampInv(8, 1), held) / 4,
			\parray, m.panR(64));
		4.wait;
	}
};
)
x.stop;

// --- 終了 ---
~out.stop;
m.finish;
