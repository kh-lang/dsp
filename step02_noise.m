%% 1. 加噪实验参数
snrDb = 10;
toneHz = 2000;
cfg = experiment_source();
[raw,Fs] = audioread(cfg.file);
x = mean(raw,2);  % 与 step01 的频谱分析一致，左右声道取平均
N = length(x);
t = (0:N-1)'/Fs;
assert(toneHz > 0 && toneHz < Fs/2,'干扰频率必须在 0 和 Fs/2 之间');

%% 2. 两种噪声分别加到原声上。固定随机序列，便于复现实验
stream = RandStream('mt19937ar','Seed',2026);
w = randn(stream,N,1);
s = sin(2*pi*toneHz*t);
% SNR = 10*log10(信号功率/噪声功率)，功率是幅值平方的平均值
noisePower = mean(x.^2)/10^(snrDb/10);
nWhite = w * sqrt(noisePower/mean(w.^2));
nTone  = s * sqrt(noisePower/mean(s.^2));
yWhite = x + nWhite;
yTone  = x + nTone;
measured = 10*log10(mean(x.^2)./mean(([yWhite yTone]-x).^2,1));
fprintf('White SNR = %.3f dB, Tone SNR = %.3f dB\n',measured);
assert(all(abs(measured-snrDb)<1e-6),'实测信噪比与设定不一致');
if ~isfolder(cfg.folder), mkdir(cfg.folder); end
save(cfg.cache,'x','Fs','yWhite','yTone','snrDb','toneHz');

%% 3. 每一列是一段录音。统一坐标范围，便于比较
signals = [x yWhite yTone];
labels = ["原始"+cfg.label, "高斯白噪声 + "+cfg.label, sprintf('%g Hz 单频干扰 + %s',toneHz,cfg.label)];
k = (0:floor(N/2))';
f = k*Fs/N;
X = fft(signals,[],1);
A = abs(X(k+1,:))/N;
inside = k>0 & k<N/2;
A(inside,:) = 2*A(inside,:);
% 用对数刻度观察微弱的噪声，参考幅值为 1
AdB = 20*log10(max(A,1e-7));
peak = 1.05*max(abs(signals(:)));
figure(2); clf
set(gcf,'Name',char(cfg.label))
tiledlayout(3,2,'TileSpacing','compact');
for j = 1:3
    nexttile
    plot(t,signals(:,j)); grid on
    xlim([0 N/Fs]); ylim([-peak peak])
    title(labels(j)); xlabel('时间 (s)'); ylabel('幅值')
    nexttile
    plot(f,AdB(:,j)); grid on
    xlim([0 Fs/2]); ylim([-140 0])
    title('单边幅度谱'); xlabel('频率 (Hz)'); ylabel('幅度 (dB)')
    if j==3
        xline(toneHz,'--',sprintf('%g Hz',toneHz));
    end
end
sgtitle(sprintf('%s与两种加噪结果  |  输入信噪比 %g dB',cfg.label,snrDb))
% 试听时统一缩放，避免强噪声超出播放范围
playGain = 1/max(1,peak);
% 分别执行 sound(playGain*x,Fs)、sound(playGain*yWhite,Fs)、sound(playGain*yTone,Fs)
