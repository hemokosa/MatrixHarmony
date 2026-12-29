// ============================================================
// MatrixHarmonyLib - 音響和声ライブコーディングライブラリ
// ============================================================
//
// 使い方:
//   1. このファイル全体を評価する (Cmd+Shift+Enter)
//   2. m.boot で起動
//   3. ~out = m.matrix で64本SinOscマトリクスを定義
//   4. m.send(~out, ...) でパラメータを設定
//
// ライブラリは解釈変数 m に格納される。
// ProxySpace を push した後も m.xxx でアクセスできる。
// ============================================================
(
m = m ? ();
m.know = true;

// -----------------------------------------------------------
// 音程比(純正律)
// -----------------------------------------------------------
m.unison     = 1;
m.minor2     = 16/15;   // 短2度
m.smallWhole = 10/9;    // 小全音
m.major2     = 9/8;     // 長2度
m.minor3     = 6/5;     // 短3度
m.major3     = 5/4;     // 長3度
m.perfect4   = 4/3;     // 完全4度
m.aug4       = 45/32;   // 増4度
m.dim5       = 64/45;   // 減5度
m.perfect5   = 3/2;     // 完全5度
m.minor6     = 8/5;     // 短6度
m.major6     = 5/3;     // 長6度
m.natural7   = 7/4;     // 自然7度
m.minor7     = 16/9;    // 短7度
m.major7     = 15/8;    // 長7度
m.octave     = 2;       // オクターブ

// 音程グループ
m.allIntervals = [16/15, 10/9, 9/8, 6/5, 5/4, 4/3, 45/32, 64/45, 3/2, 8/5, 5/3, 7/4, 16/9, 15/8];
m.consonant    = [6/5, 5/4, 3/2, 8/5, 5/3];
m.dissonant    = [16/15, 9/8, 16/9, 15/8];
m.seconds      = [16/15, 10/9, 9/8];
m.thirds       = [6/5, 5/4];
m.fourths      = [4/3, 45/32];
m.fifths       = [64/45, 3/2];
m.sixths       = [8/5, 5/3];
m.sevenths     = [7/4, 16/9, 15/8];

// 和音テンプレート
m.majorTriad = [1, 5/4, 3/2];
m.minorTriad = [1, 6/5, 3/2];
m.dom7  = [1, 5/4, 3/2, 16/9];
m.maj7  = [1, 5/4, 3/2, 15/8];
m.min7  = [1, 6/5, 3/2, 16/9];

// ドミナント・モーション用
m.semitoneUp   = 16/15;
m.semitoneDown = 15/16;
m.dominantRatios = [15/16, 16/15];

// n平均律
m.et = { |self, n=12| 2 ** (1/n) };

// -----------------------------------------------------------
// 周波数配列
// -----------------------------------------------------------

// 倍音列(等差数列)
m.harm = { |self, n=8, start=1, step=1|
	Array.series(n, start, step)
};

// 下方倍音列
m.subharm = { |self, n=8|
	Array.series(n, 1, 1).reciprocal
};

// 音程列(等比数列)
m.intv = { |self, n=8, ratio=1.5, start=1|
	Array.geom(n, start, ratio)
};

// 伸縮した倍音列(octave = 2.1 なら、2倍音が2.1倍になる)
m.stretch = { |self, n=8, octave=2.1|
	Array.series(n, 1, 1) ** octave.log2
};

// オクターブごとに等間隔の倍音列(elastic overtones)
// 2のべき乗番目は octave のべき乗になり、その間を等間隔に埋める
// デフォルトの octave では、12等分した5度の第2倍音が基音の第3倍音と一致する
m.elastic = { |self, n=8, octave=1.9725786270914|
	Array.series(n, 1, 1).collect { |k|
		var p = k.log2.floor;
		(octave ** p) * (1 + ((k / (2 ** p) - 1) * (octave - 1)))
	}
};

// 硬い弦の倍音列(ピアノの弦など)。b が大きいほど上の倍音が高くずれる
m.string = { |self, n=8, b=0.0004|
	var k = Array.series(n, 1, 1);
	k * ((1 + (b * k * k)) / (1 + b)).sqrt
};

// ランダムな音程連鎖(累積積)
m.chain = { |self, n=8, pool|
	var arr = Array.fill(n, 1.0);
	pool = pool ?? { [6/5, 5/4] };
	(n-1).do { |i| arr[i+1] = arr[i] * pool.choose };
	arr
};

// ランダムな下行音程連鎖
m.chainDown = { |self, n=8, pool|
	var arr = Array.fill(n, 1.0);
	pool = pool ?? { [5/6, 4/5, 2/3] };
	(n-1).do { |i| arr[i+1] = arr[i] * pool.choose };
	arr
};

// -----------------------------------------------------------
// 振幅配列
// -----------------------------------------------------------

// 一定振幅
m.ampFlat = { |self, n=64|
	Array.fill(n, 1).normalizeSum
};

// 倍音次数に反比例(nH x nI マトリクス)
m.ampInv = { |self, nH=8, nI=8|
	(Array.series(nH, 1, 1).reciprocal *.x Array.fill(nI, 1)).normalizeSum
};

// 倍音次数に反比例(逆順=高次倍音強調)
m.ampInvRev = { |self, nH=8, nI=8|
	(Array.series(nH, 1, 1).reciprocal *.x Array.fill(nI, 1)).reverse.normalizeSum
};

// 高域強調
m.ampProg = { |self, nH=8, nI=8|
	(Array.series(nH, 1, 1) *.x Array.series(nI, 1, 1)).normalizeSum
};

// 積の逆数(距離に反比例)
m.ampProdInv = { |self, nH=8, nI=8|
	(Array.series(nH, 1, 1) *.x Array.series(nI, 1, 1)).reciprocal.normalizeSum
};

// ランダム振幅(一様分布)
m.ampRand = { |self, n=64|
	Array.rand(n, 0.0, 1.0).normalizeSum
};

// ランダム振幅(指数分布)
m.ampExp = { |self, n=64|
	Array.exprand(n, 0.001, 1.0).normalizeSum
};

// 疎な振幅(部分集合)
m.ampSparse = { |self, n=64, density=0.3|
	self.normalize(Array.rand(n, 0.0, 1.0) * Array.fill(n, {
		[0, 1].wchoose([1.0 - density, density])
	}))
};

// 対角成分だけの振幅(第k倍音は第k音だけで鳴る = 最大のもつれ)
m.ampDiag = { |self, n=8|
	Array.fill(n * n, { |i| (i % (n + 1) == 0).binaryValue }).normalizeSum
};

// 振幅の絶対値の総和を1にする(負数・複素数も可)
m.normalize = { |self, amps|
	var sum = amps.abs.sum;
	if(sum > 0) { amps / sum } { amps }
};

// -----------------------------------------------------------
// 位相(絶対値1の複素数。振幅配列に掛けて使う)
// -----------------------------------------------------------

m.phase = { |self, phis| phis.collect { |phi| Polar(1.0, phi).asComplex } };
m.phaseR = { |self, n=64| self.phase(Array.rand(n, 0.0, 2pi)) };

// -----------------------------------------------------------
// パン配列
// -----------------------------------------------------------

m.panC = { |self, n=64| Array.fill(n, 0.0) };
m.panR = { |self, n=64| Array.rand2(n, 1.0) };

// スピーカー番号(0から)をパン位置に変換する。2chでは偶数が左、奇数が右
m.panAt = { |self, speakers|
	if(self.channels == 2) { speakers % 2 * 2 - 1 } { speakers * 2 - 1 / self.channels }
};

// -----------------------------------------------------------
// 変換
// -----------------------------------------------------------

// 音響ドミナント・シフト(各線を半音上下にずらす)
m.dominant = { |self, freqs, ratios|
	ratios = ratios ?? { [15/16, 16/15] };
	freqs * Array.fill(freqs.size, { ratios.choose })
};

// デチューン(ゆらぎ)
// amount は freqs と同じ単位。周波数比の配列には base を渡すと Hz で指定できる
m.detune = { |self, freqs, amount=5.0, base=1|
	freqs + (Array.rand2(freqs.size, amount.asFloat) / base)
};

// 比の配列を n平均律のいちばん近い音に移す(period は音階が一周する比)
m.snap = { |self, ratios, n=12, period=2|
	period ** ((ratios.log / period.log * n).round / n)
};

// 適応調律: 不協和度が下がる方へ、音程を少しずつ動かす(最初の音は固定)
// partials は倍音列、intervals は音程列。動かした音程列を返す
m.adapt = { |self, partials, intervals, amps, base=220, iter=100, step=5|
	var cents = intervals.ratiomidi * 100;
	var cost = { |c| self.roughness(base * (partials *.x (2 ** (c / 1200))), amps) };
	amps = amps ?? { self.ampInv(partials.size, intervals.size) };
	iter.do { |n|
		var slope = cents.collect { |c, j|
			if(j == 0) { 0 } { cost.(cents.copy.put(j, c + 0.5)) - cost.(cents.copy.put(j, c - 0.5)) }
		};
		var steepest = slope.abs.maxItem;
		if(steepest > 0) { cents = cents - (slope / steepest * step * (0.98 ** n)) };
	};
	2 ** (cents / 1200)
};

// 振幅の間引き
m.thin = { |self, amps, keepRatio=0.5|
	self.normalize(amps * Array.fill(amps.size, {
		[0.001, 1.0].wchoose([1.0 - keepRatio, keepRatio])
	}))
};

// 振幅の減衰
m.fade = { |self, amps, factor=0.5|
	self.normalize(amps * Array.fill(amps.size, { [factor, 1.0].choose }))
};

// 射影: 第k倍音(1から) / 第j音(0から)だけを残す。省略した側は全部残る
m.proj = { |self, amps, nI=8, k, j|
	amps.collect { |a, n|
		if((k.isNil or: { (n div: nI) + 1 == k }) and: { j.isNil or: { n % nI == j } }) { a } { 0 }
	}
};

// -----------------------------------------------------------
// 分析
// -----------------------------------------------------------

// もつれの度合い。0 = 音色と和声の積に分解できる、上限は 1 - (1 / min(nH, nI))
m.entanglement = { |self, amps, nI=8|
	var rows = amps.collect(_.asComplex).clump(nI);
	var overlaps = rows.collect { |u|
		rows.collect { |v| (u * v.collect(_.conjugate)).sum.magnitude.squared }.sum
	};
	1 - (overlaps.sum / amps.abs.squared.sum.squared)
};

// 縮退: 周波数が一致する要素の番号を組にして返す(tol は許容する比のずれ)
m.degen = { |self, freqs, tol=1e-6|
	freqs.order
	.separate { |a, b| freqs[b] / freqs[a] > (1 + tol) }
	.select { |group| group.size > 1 }
};

// 共鳴: 弦A(freqsA, ampsA)が鳴ったとき、弦B(freqsB)に生じる複素振幅
// 周波数と width(共鳴する幅)は Hz
m.sympathy = { |self, freqsA, ampsA, freqsB, width=1|
	freqsB.collect { |f|
		freqsA.collect { |g, i| ampsA[i] / Complex(1, (f - g) / width) }.sum
	}
};

// 不協和度(セサレスのモデル)。freqs は Hz。位相は計算に入らない
m.roughness = { |self, freqs, amps|
	var order = freqs.order, f = freqs[order], a = amps.abs[order], sum = 0;
	(f.size - 1).do { |i|
		var s = 0.24 / (0.0207 * f[i] + 18.96);
		(i + 1 .. f.size - 1).do { |j|
			var x = s * (f[j] - f[i]);
			// 離れた組の寄与は無視できる
			if(x < 8) { sum = sum + (min(a[i], a[j]) * 5 * (exp(-3.51 * x) - exp(-5.75 * x))) }
		}
	};
	sum
};

// 不協和曲線: 同じ音色の2音を 0 セントから1セントずつ離したときの不協和度
m.dissCurve = { |self, partials, amps, base=500, range=1250|
	amps = amps ?? { 1 ! partials.size };
	(0..range).collect { |c|
		self.roughness(base * (partials ++ (partials * (2 ** (c / 1200)))), amps ++ amps)
	}
};

// 曲線の谷の位置(m.dissCurve に使うとセント値になる)
m.valleys = { |self, curve|
	(1 .. curve.size - 2).select { |i| (curve[i] < curve[i-1]) and: { curve[i] < curve[i+1] } }
};

// -----------------------------------------------------------
// シンセ関数(Functionを返す → ProxySpaceで ~out = m.xxx)
// -----------------------------------------------------------

// 出力チャンネル数。m.boot の第2引数でも変えられる
m.channels = m[\channels] ? 2;

// パン位置 -1..1 をスピーカーに割り当てる。スピーカー配置に合わせて差し替えてよい
// 2ch: 左から右。それ以外: 円周を時計回りに一周(0 = 正面、-1 と 1 = 背面)
m.place = { |self, sig, pos, level=1|
	if(self.channels == 2) {
		Pan2.ar(sig, pos, level)
	} {
		PanAz.ar(self.channels, sig, pos, level)
	}
};

// 複素振幅をもつ正弦波。実部が sin、虚部が cos を受け持つ
m.osc = { |self, freq, re, im|
	SinOsc.ar(freq, 0, re) + SinOsc.ar(freq, pi/2, im)
};

// 16本の線(Klang): 音色探索用
m.line16 = { |self|
	{ |base=441, fscale=1, foffset=0, pan=0, level=0.8|
		var farray = Control.names(\farray).kr(Array.fill(16, 0)) * base;
		var aarray = Control.names(\aarray).kr(Array.fill(16, 1).normalizeSum);
		var iarray = Control.names(\iarray).kr(Array.fill(16, 0));
		var phases = Array.fill(16, 0) ++ Array.fill(16, pi/2);
		self.place(Klang.ar(`[farray ++ farray, aarray ++ iarray, phases], fscale, foffset), pan, level)
	}
};

// 64本の線(SinOsc): マトリクス和音の基本
m.matrix = { |self|
	{ |base=441, level=0.8|
		var farray = Control.names(\farray).kr(Array.fill(64, 0));
		var aarray = Control.names(\aarray).kr(Array.fill(64, 0));
		var iarray = Control.names(\iarray).kr(Array.fill(64, 0));
		var parray = Control.names(\parray).kr(Array.fill(64, 0));
		Mix.new(self.place(
			self.osc(farray * base, aarray, iarray),
			parray, level))
	}
};

// 64本 + 線形補間: 音響和声(和音遷移)用
m.interp = { |self|
	{ |dur=10, base1=441, base2=441, level=0.8|
		var fa1 = Control.names(\farray1).kr(Array.fill(64, 0));
		var fa2 = Control.names(\farray2).kr(Array.fill(64, 0));
		var aa1 = Control.names(\aarray1).kr(Array.fill(64, 0));
		var aa2 = Control.names(\aarray2).kr(Array.fill(64, 0));
		var ia1 = Control.names(\iarray1).kr(Array.fill(64, 0));
		var ia2 = Control.names(\iarray2).kr(Array.fill(64, 0));
		var pa1 = Control.names(\parray1).kr(Array.fill(64, 0));
		var pa2 = Control.names(\parray2).kr(Array.fill(64, 0));
		Mix.new(self.place(
			self.osc(
				Line.kr(fa1 * base1, fa2 * base2, dur),
				Line.kr(aa1, aa2, dur),
				Line.kr(ia1, ia2, dur)),
			Line.kr(pa1, pa2, dur), level))
	}
};

// 2 x 32本: ポリコード用
m.dual = { |self|
	{ |base1=441, base2=441, level=0.4|
		var fa1 = Control.names(\farray1).kr(Array.fill(32, 0));
		var fa2 = Control.names(\farray2).kr(Array.fill(32, 0));
		var aa1 = Control.names(\aarray1).kr(Array.fill(32, 0));
		var aa2 = Control.names(\aarray2).kr(Array.fill(32, 0));
		var ia1 = Control.names(\iarray1).kr(Array.fill(32, 0));
		var ia2 = Control.names(\iarray2).kr(Array.fill(32, 0));
		var pa1 = Control.names(\parray1).kr(Array.fill(32, 0));
		var pa2 = Control.names(\parray2).kr(Array.fill(32, 0));
		Mix.new(self.place(
			self.osc(
				(fa1 * base1) ++ (fa2 * base2),
				aa1 ++ aa2,
				ia1 ++ ia2),
			pa1 ++ pa2, level))
	}
};

// 2 x 32本 + 線形補間: 二重和声進行用
m.dualInterp = { |self|
	{ |dur=10, base11=441, base12=441, base21=441, base22=441, level=0.4|
		var fa11 = Control.names(\farray11).kr(Array.fill(32, 0));
		var fa12 = Control.names(\farray12).kr(Array.fill(32, 0));
		var fa21 = Control.names(\farray21).kr(Array.fill(32, 0));
		var fa22 = Control.names(\farray22).kr(Array.fill(32, 0));
		var aa11 = Control.names(\aarray11).kr(Array.fill(32, 0));
		var aa12 = Control.names(\aarray12).kr(Array.fill(32, 0));
		var aa21 = Control.names(\aarray21).kr(Array.fill(32, 0));
		var aa22 = Control.names(\aarray22).kr(Array.fill(32, 0));
		var ia11 = Control.names(\iarray11).kr(Array.fill(32, 0));
		var ia12 = Control.names(\iarray12).kr(Array.fill(32, 0));
		var ia21 = Control.names(\iarray21).kr(Array.fill(32, 0));
		var ia22 = Control.names(\iarray22).kr(Array.fill(32, 0));
		var pa11 = Control.names(\parray11).kr(Array.fill(32, 0));
		var pa12 = Control.names(\parray12).kr(Array.fill(32, 0));
		var pa21 = Control.names(\parray21).kr(Array.fill(32, 0));
		var pa22 = Control.names(\parray22).kr(Array.fill(32, 0));
		var f1 = (fa11 * base11) ++ (fa21 * base21);
		var f2 = (fa12 * base12) ++ (fa22 * base22);
		Mix.new(self.place(
			self.osc(
				Line.kr(f1, f2, dur),
				Line.kr(aa11 ++ aa21, aa12 ++ aa22, dur),
				Line.kr(ia11 ++ ia21, ia12 ++ ia22, dur)),
			Line.kr(pa11 ++ pa21, pa12 ++ pa22, dur), level))
	}
};

// -----------------------------------------------------------
// セットアップ & トランスポート
// -----------------------------------------------------------

m.boot = { |self, fadeTime=1.0, channels|
	var server = Server.default;
	self.channels = channels ? self.channels;
	if(server.serverRunning) {
		if(server.options.numOutputBusChannels < self.channels) {
			"出力チャンネル数を増やすには Server.default.quit の後で m.boot を評価してください".warn
		}
	} {
		server.options.numBuffers = 1024 * 32;
		server.options.memSize = 8192 * 32;
		server.options.maxNodes = 1024 * 64;
		server.options.numWireBufs = 1024 * 8;
		server.options.numOutputBusChannels = self.channels;
		server.options.numInputBusChannels = 2;
		server.boot
	};
	server.recSampleFormat = "int16";
	server.recChannels = self.channels;
	NodeProxy.defaultNumAudio = self.channels;
	p = ProxySpace.push(server);
	p.fadeTime = fadeTime;
	p.clock = TempoClock.default;
	"MatrixHarmony: ready (% channels)".format(self.channels).postln;
};

// パラメータ設定 + リビルド
// aarray(aarray1, aarray12, ...)が複素数なら、虚部を対応する iarray に振り分ける
m.send = { |self, proxy ... args|
	var split = args.clump(2).collect { |pair|
		var key = pair[0].asString, val = pair[1];
		if(key.beginsWith("aarray")) {
			[pair[0], val.real, key.replace("aarray", "iarray").asSymbol, val.imag]
		} { pair }
	};
	proxy.setn(*split.flatten(1)).rebuild;
};

// 終了
m.finish = { |self, fadeOut=10|
	p !? { p.end(fadeOut); p.clear.pop; p.free };
	p = nil;
};

// -----------------------------------------------------------
// 連続補間(3つ以上のマトリクスを順に線形補間)
// -----------------------------------------------------------

// マトリクス列を順に補間するTaskProxyを返す
// proxy: interp シンセを割り当てた NodeProxy (~out = m.interp)
// specs: マトリクス仕様の配列。各要素は Event:
//   (base: 441, farray: [...], aarray: [...], parray: [...])
// dur: 各遷移の補間時間(秒)
// dt: 各遷移後の待機時間(秒、dur以上を推奨)
// repeat: true で無限ループ
//
// 使い方:
//   x = m.interpSeq(~out, specs, dur: 5, dt: 5);
//   x.play;  // 開始
//   x.stop;  // 停止
m.interpSeq = { |self, proxy, specs, dur=5, dt=5, repeat=true, level=0.4|
	var task = TaskProxy.new;
	task.source = {
		var n = specs.size;
		var doOnce = {
			(n - 1).do { |i|
				var s1 = specs[i];
				var s2 = specs[i + 1];
				self.send(proxy,
					\level, level, \dur, dur,
					\base1, s1[\base] ? 441,
					\base2, s2[\base] ? 441,
					\farray1, s1[\farray],
					\farray2, s2[\farray],
					\aarray1, self.normalize(s1[\aarray]),
					\aarray2, self.normalize(s2[\aarray]),
					\parray1, s1[\parray] ? Array.fill(64, 0.0),
					\parray2, s2[\parray] ? Array.fill(64, 0.0));
				dt.wait;
			};
		};
		if(repeat) { loop { doOnce.value } } { doOnce.value };
	};
	task
};

// -----------------------------------------------------------
// 打鍵
// -----------------------------------------------------------

// 線を同時に鳴らし、1本ずつ指数的に減衰させる。消えたら自動で終わる
// decay は 110 Hz の線が60 dB減るまでの秒数で、高い線ほど早く消える
m.strike = { |self, base=110, freqs, amps, decay=12, pans=0, level=0.8|
	var hz = base * freqs, t60 = decay * ((110 / hz) ** 0.5), dur = t60.maxItem;
	{
		var env = (Line.kr(0, dur, dur, doneAction: 2) * -6.91 / t60).exp;
		Mix(self.place(self.osc(hz, amps.real * env, amps.imag * env), pans, level))
	}.play(fadeTime: 0.005)
};

// -----------------------------------------------------------
// 保持音
// -----------------------------------------------------------

m.pedal = { |self, freq=8820, amp=0.1, key=\pedal|
	p[key] = { SinOsc.ar(freq.dup(self.channels), 0, amp, 0) };
	p[key].play;
};

m.pedalPulse = { |self, freq=70, rate=10, amp=0.3, key=\pedal|
	p[key] = { SinOsc.ar(freq.dup(self.channels), 0, LFPulse.kr(rate, 0, 0.5, amp), 0) };
	p[key].play;
};

m.pedalImpulse = { |self, rate=2, amp=0.5, key=\pedal|
	p[key] = { Impulse.ar(rate.dup(self.channels), 0, amp) };
	p[key].play;
};

m.pedalNoise = { |self, amp=0.01, key=\pedal|
	p[key] = { WhiteNoise.ar(amp.dup(self.channels)) };
	p[key].play;
};

m.pedalStop = { |self, key=\pedal| p[key].stop };

// -----------------------------------------------------------
"MatrixHarmonyLib loaded.".postln;
"  m.boot     to start".postln;
"  m.send     to set parameters".postln;
"  m.finish   to end".postln;
)
