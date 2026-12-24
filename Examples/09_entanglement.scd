// ============================================================
// Matrix Harmony - 09: もつれ(分解できない和音)
// ============================================================
// 最初に MatrixHarmonyLib.scd を評価しておくこと。
//
// ここでいう「もつれ」は、振幅マトリクスが音色と和声の積に
// 分解できないこと。m.entanglement は、分解できる和音で0になる。
// 8 x 8 での最大値は 0.875。
// ============================================================

m.boot;

~out = m.matrix;
~out.play;


// ===== もつれを測る =====

m.entanglement(m.ampInv(8, 8));             // 0(計算誤差で 1e-15 程度の値が出る)
m.entanglement(m.ampProdInv(8, 8));         // 0
m.entanglement(m.ampRand(64));              // 評価のたびに変わる
m.entanglement(m.ampSparse(64, 0.3));       // まばらにすると大きくなりやすい
m.entanglement(m.ampDiag(8));               // 0.875(最大)
m.entanglement(m.ampInv(16, 4), 4);         // 16倍音 x 4音なら、第2引数に音の数を渡す


// ===== 1音ずつ取り出して聴く =====

// 積の和音: どの音も同じ音色
(
var amps = m.ampInv(8, 8);
x = TaskProxy.new;
x.source = {
	8.do { |j|
		m.send(~out, \base, 100,
			\farray, m.harm(8) *.x m.intv(8, m.perfect4),
			\aarray, m.normalize(m.proj(amps, 8, nil, j)) * 0.3,
			\parray, m.panC(64));
		1.5.wait;
	};
	// 最後に全体を鳴らす
	m.send(~out, \aarray, amps);
};
x.play;
)
x.stop;

// もつれた和音: 音ごとに音色が違う
(
var amps = m.ampSparse(64, 0.4);
"entanglement: %".format(m.entanglement(amps).round(0.001)).postln;
x = TaskProxy.new;
x.source = {
	8.do { |j|
		m.send(~out, \base, 100,
			\farray, m.harm(8) *.x m.intv(8, m.perfect4),
			\aarray, m.normalize(m.proj(amps, 8, nil, j)) * 0.3,
			\parray, m.panC(64));
		1.5.wait;
	};
	m.send(~out, \aarray, amps);
};
x.play;
)
x.stop;

// 最大のもつれ: 第k倍音は第k音だけで鳴る
m.send(~out, \base, 100,
	\farray, m.harm(8) *.x m.intv(8, m.perfect4),
	\aarray, m.ampDiag(8),
	\parray, m.panC(64));

// 行を入れ替えても、もつれは最大のまま。評価のたびに響きが変わる
m.send(~out, \base, 100,
	\farray, m.harm(8) *.x m.intv(8, m.perfect4),
	\aarray, m.ampDiag(8).clump(8).scramble.flat,
	\parray, m.panC(64));


// ===== もつれをつまみにする =====

// mix を 0.0 から 1.0 まで書き換えて聴きくらべる
(
var mix = 0.5;
var amps = m.ampInv(8, 8).blend(m.ampDiag(8), mix);
"entanglement: %".format(m.entanglement(amps).round(0.001)).postln;
m.send(~out, \base, 100,
	\farray, m.harm(8) *.x m.intv(8, m.perfect4),
	\aarray, amps,
	\parray, m.panC(64));
)


// ===== 位相だけのもつれ =====

// 音量は全部同じで、位相だけがばらばら。それでも積には分解できない
(
var amps = m.ampFlat(64) * m.phaseR(64);
"entanglement: %".format(m.entanglement(amps).round(0.001)).postln;
"entanglement of |a|: %".format(m.entanglement(amps.abs).round(0.001)).postln;
m.send(~out, \base, 100,
	\farray, m.harm(8) *.x m.intv(8, m.perfect5),
	\aarray, amps,
	\parray, m.panC(64));
)


// ===== もつれと解決 =====

// 周波数を固定したまま、振幅のもつれだけで緊張と弛緩をつくる
p.fadeTime = 0;
~out = m.interp;

(
var freqs = m.harm(8) *.x m.intv(8, m.perfect4);
var specs = [0, 1, 0].collect { |mix|
	(base: 100, farray: freqs,
		aarray: m.ampInv(8, 8).blend(m.ampDiag(8).clump(8).scramble.flat, mix),
		parray: m.panC(64))
};
x = m.interpSeq(~out, specs, 8, 10);
x.play;
)
x.stop;

// 周波数のほうを積でなくす(音響ドミナント)。同じ関数で周波数マトリクスも測れる
(
var tonic = m.harm(8) *.x m.intv(8, m.perfect5);
var dominant = m.dominant(tonic);
"tonic: %  dominant: %".format(
	m.entanglement(tonic).round(0.0001), m.entanglement(dominant).round(0.0001)).postln;
m.send(~out, \dur, 10, \base1, 100, \base2, 100,
	\farray1, dominant, \farray2, tonic,
	\aarray1, m.ampInv(8, 8), \aarray2, m.ampInv(8, 8),
	\parray1, m.panC(64), \parray2, m.panC(64));
)

// --- 終了 ---
~out.stop;
m.finish;
