%% 1. 读取 Step02 的同一组实验数据
rootDir = fileparts(mfilename('fullpath'));
cfg = experiment_source();
if ~isfile(cfg.cache)
    run(fullfile(rootDir,'step02_noise.m'));
end
load(cfg.cache,'x','Fs','yWhite','yTone','toneHz','snrDb');
fprintf('%s | Fs = %d Hz | 输入 %g dB | 单频 %g Hz\n',cfg.label,Fs,snrDb,toneHz);
N = numel(x);
t = (0:N-1)'/Fs;
inputs = [yWhite yTone];
% 与 inputs 的两列逐一对应，Step04 沿用这一组标签。
noiseLabels = ["高斯白噪声", sprintf('%g Hz 单频干扰',toneHz)];
names = noiseLabels + " · " + ["FIR 低通","FIR 带阻"];

%% 2. 每对相邻的通带、阻带边界之间是过渡带，单位 Hz
edges = {[3400 4000], toneHz + [-200 -50 50 200]};
levels = {[1 0], [1 0 1]};
Rp = 1;                         % 最大通带波动，dB
As = 60;                        % 最小阻带衰减，dB
out = zeros(N,2);
delay = zeros(1,2);
figure(3); clf
set(gcf,'Name',char(cfg.label))
tiledlayout(2,1,'TileSpacing','compact');
for j = 1:2
    F = edges{j};
    assert(F(1)>0 && F(end)<Fs/2 && all(diff(F)>0),'请检查频带边界');
    % 凯泽窗估阶留 6 dB 余量，再用 freqz 核对实际响应
    dev = 10^(-(As+6)/20)*ones(size(levels{j}));
    [ord,Wn,beta,kind] = kaiserord(F,levels{j},dev,Fs);
    ord = 2*ceil(ord/2);         % 偶数阶对称 FIR 的延时为整数
    b = fir1(ord,Wn,kind,kaiser(ord+1,beta),'noscale');
    firCoeffs{j} = b;            % Step05 复用本次设计
    [H,hz] = freqz(b,1,131072,Fs);
    db = 20*log10(max(abs(H),1e-8));
    if j==1
        pass = hz<=F(1); stop = hz>=F(2);
        viewHz = [0 8000];
    else
        pass = hz<=F(1) | hz>=F(4); stop = hz>=F(2) & hz<=F(3);
        viewHz = toneHz + [-600 600];
    end
    ripple = max(db(pass))-min(db(pass));
    attenuation = -max(db(stop));
    fprintf('FIR %d: order %d, ripple %.4f dB, stop %.2f dB\n',j,ord,ripple,attenuation);
    assert(ripple<=Rp && attenuation>=As,'未达到指标，请增加阶数或设计余量');
    nexttile
    plot(hz,db); grid on; xlim(viewHz); ylim([-110 5])
    xline(F,':'); yline(-As,'--','-60 dB');
    title(sprintf('%s（%d 阶）',names(j),ord)); xlabel('频率 (Hz)'); ylabel('增益 (dB)')

    % 末尾补零保留滤波尾部，再移除群延时，恢复原始时间轴
    delay(j) = ord/2;
    filtered = fftfilt(b,[inputs(:,j); zeros(delay(j),1)]);
    out(:,j) = filtered(delay(j)+(1:N));
end

%% 3. 用共同的有效区间计算信噪比，排除首尾瞬态
idx = (1+max(delay)):(N-max(delay));
assert(~isempty(idx),'录音太短，无法去除边界瞬态');
snrRef = @(z) 10*log10(sum(x(idx).^2)./sum((z(idx,:)-x(idx)).^2,1));
snrIn = snrRef(inputs);
snrOut = snrRef(out);
firWhite = out(:,1);
firTone = out(:,2);
playGain = 1/max(1,max(abs([x inputs out]),[],'all'));
% 依次试听 sound(playGain*yWhite,Fs) 和 sound(playGain*firWhite,Fs)
% 单频组用 sound(playGain*yTone,Fs) 和 sound(playGain*firTone,Fs)

%% 4. 对比波形与频谱，单频组放大干扰频率附近
figure(4); clf
set(gcf,'Name',char(cfg.label))
tiledlayout(2,2,'TileSpacing','compact');
f = (0:floor(N/2))'*Fs/N;
for j = 1:2
    fprintf('SNR %d: %.3f -> %.3f dB (%+.3f dB)\n',j,snrIn(j),snrOut(j),snrOut(j)-snrIn(j));
    pair = [inputs(:,j) out(:,j)];
    axTime = nexttile;
    plot(t,pair); grid on; axis tight
    axTime.TitleHorizontalAlignment = 'left';
    title(names(j))
    subtitle(sprintf('时域波形 · 输出 SNR %.2f dB',snrOut(j)))
    xlabel('时间 (s)'); ylabel('幅值'); legend('滤波前','滤波后')
    amp = abs(fft(pair))/N;
    amp = amp(1:numel(f),:);
    mid = f>0 & f<Fs/2;
    amp(mid,:) = 2*amp(mid,:);
    axFreq = nexttile;
    plot(f,20*log10(max(amp,1e-8))); grid on; ylim([-150 0])
    if j==1, xlim([0 Fs/2]); else, xlim(toneHz+[-600 600]); end
    axFreq.TitleHorizontalAlignment = 'left';
    title(noiseLabels(j) + " · 单边幅度谱"); xlabel('频率 (Hz)'); ylabel('幅度 (dB)')
    legend('滤波前','滤波后')
end
