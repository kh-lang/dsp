function r = dsp_trial(file,snrDb,toneHz,isTone,method,cutoff)
if nargin<5, method='对比'; end
if nargin<6, cutoff=4000; end
compare=strcmp(method,'对比');
useStop=compare && isTone;
kalman=strcmp(method,'卡尔曼滤波');
custom=ismember(string(method),["高频噪声滤波器","低频噪声滤波器"]);
% Step07 单次实验。保持与 Step06 相同的噪声种子和 10 dB 延时基准。
[raw,fs] = audioread(file);
x = mean(raw,2);
N = numel(x);
assert(fs>8000 && any(x) && all(isfinite(x)),'请选择采样率超过 8 kHz 的非静音音频。')
assert(toneHz>200 && toneHz+200<fs/2,'干扰频率须在 200 Hz 与 Fs/2 - 200 Hz 之间。')
t = (0:N-1)'/fs;
if isTone
    v = sin(2*pi*toneHz*t);
else
    v = randn(RandStream('mt19937ar','Seed',2026),N,1);
end
v = v*sqrt(mean(x.^2)/mean(v.^2));
y = x + v*10^(-snrDb/20);

% 两种实验使用统一的边界裁剪长度
bands = {[3400 4000],toneHz+[-200 -50 50 200]};
levels = {[1 0],[1 0 1]};
for k = 1:2
    [n,w,beta,kind] = kaiserord(bands{k},levels{k},10^(-66/20)*ones(size(levels{k})),fs);
    d(k) = ceil(n/2);
    if k==1+useStop
        b = fir1(2*d(k),w,kind,kaiser(2*d(k)+1,beta),'noscale');
        F = bands{k};
    end
end
pad = max(d);
idx = (1+pad):(N-pad);
assert(~isempty(idx) && any(x(idx)),'有效音频过短或全为静音。')
if useStop
    wp = F([1 4]); ws = F(2:3); mode = 'stop';
else
    wp = F(1); ws = F(2); mode = 'low';
end
if custom
    assert(cutoff>0 && cutoff<fs/2,'截止频率必须大于 0 且小于 %.0f Hz。',fs/2)
    n=4; w=cutoff/(fs/2); F=cutoff;
    if strcmp(method,'低频噪声滤波器'), mode='high'; end
else
    [n,w] = buttord(wp/(fs/2),ws/(fs/2),1,60);
end
[z,p,g] = butter(n,w,mode);
assert(all(abs(p)<1),'IIR 滤波器不稳定。')
[sos,g] = zp2sos(z,p,g);
sos(1,1:3) = g*sos(1,1:3);
ref = sosfilt(sos,x+v/sqrt(10));
[c,lags] = xcorr(ref,x,pad);
[~,m] = max(c(lags>=0));
shift = [d(1+useStop),m-1];
yf = fftfilt(b,[y;zeros(pad,1)]);
yi = sosfilt(sos,[y;zeros(pad,1)]);
signals = [x,y,yf(shift(1)+(1:N)),yi(shift(2)+(1:N))];
r.order = [numel(b)-1,numel(p)];
r.edges = F;
if kalman
    % 标量随机游走模型。R 来自本实验注入的已知噪声功率。
    % 用观测差分估计过程方差，减去白噪声差分功率，设置正下限。
    R=mean((y-x).^2);
    Q=max(mean(diff(y).^2)-2*R,0.01*R);
    P=R; state=0; estimate=zeros(N,1); K=zeros(N,1);
    for i=1:N
        P=P+Q;
        K(i)=P/(P+R);
        state=state+K(i)*(y(i)-state);
        P=(1-K(i))*P;
        estimate(i)=state;
    end
    [c,lags]=xcorr(estimate,x,pad);
    [~,m]=max(c(lags>=0)); shift=m-1;
    signals=[x,y,[estimate(shift+1:end);zeros(shift,1)]];
    r.order=[]; r.kGain=K;
elseif ~compare
    col=1+~strcmp(method,'FIR 数字低通滤波器');
    signals=signals(:,[1 2 2+col]);
    shift=shift(col); r.order=r.order(col);
end
r.snr = 10*log10(sum(x(idx).^2)./sum((signals(idx,2:end)-x(idx)).^2,1));
r.fs = fs; r.t = t; r.signals = signals; r.shift = shift;
r.gain = 0.9/max(1,max(abs(signals),[],'all'));
r.f = (0:floor(N/2))'*fs/N;
A = abs(fft(signals))/N;
A = A(1:numel(r.f),:);
mid = r.f>0 & r.f<fs/2;
A(mid,:) = 2*A(mid,:);
r.db = 20*log10(max(A,1e-8));
if kalman, return; end
[H,r.hz] = freqz(b,1,16384,fs);
Hi = ones(size(H));
for k = 1:size(sos,1)
    Hi = Hi.*freqz(sos(k,1:3),sos(k,4:6),r.hz,fs);
end
r.response = 20*log10(max(abs([H Hi]),1e-8));
if ~compare, r.response=r.response(:,col); end
end
