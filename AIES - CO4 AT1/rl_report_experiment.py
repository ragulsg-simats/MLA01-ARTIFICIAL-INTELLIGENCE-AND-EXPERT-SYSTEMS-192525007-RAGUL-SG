import os, random, json, math
from collections import deque
import numpy as np
import matplotlib.pyplot as plt
import gymnasium as gym
import torch
import torch.nn as nn
import torch.optim as optim

OUT = '/home/ubuntu/rl_report_assets'
os.makedirs(OUT, exist_ok=True)
SEED = 7
random.seed(SEED); np.random.seed(SEED); torch.manual_seed(SEED)

class QNetwork(nn.Module):
    def __init__(self, n_state=4, n_action=2):
        super().__init__()
        self.net = nn.Sequential(nn.Linear(n_state, 128), nn.ReLU(), nn.Linear(128, 128), nn.ReLU(), nn.Linear(128, n_action))
    def forward(self, x): return self.net(x)

class Replay:
    def __init__(self, cap=50000): self.buf=deque(maxlen=cap)
    def add(self, *x): self.buf.append(tuple(x))
    def sample(self, n):
        b=random.sample(self.buf,n); s,a,r,ns,d=zip(*b)
        return (torch.tensor(np.asarray(s),dtype=torch.float32), torch.tensor(a), torch.tensor(r,dtype=torch.float32), torch.tensor(np.asarray(ns),dtype=torch.float32), torch.tensor(d,dtype=torch.float32))
    def __len__(self): return len(self.buf)

def moving(x, w=20):
    return np.convolve(x, np.ones(w)/w, mode='valid') if len(x)>=w else np.asarray(x)

env = gym.make('CartPole-v1')
env.reset(seed=SEED)
q=QNetwork(); target=QNetwork(); target.load_state_dict(q.state_dict())
opt=optim.Adam(q.parameters(), lr=1e-3)
replay=Replay(); gamma=0.99; batch=64; eps=1.0; eps_min=0.05; eps_decay=0.992; target_every=10
rewards=[]; losses=[]; steps=0
for ep in range(350):
    s,_=env.reset(seed=SEED+ep); total=0
    for t in range(500):
        if random.random()<eps: a=env.action_space.sample()
        else:
            with torch.no_grad(): a=int(q(torch.tensor(s,dtype=torch.float32)).argmax())
        ns,r,term,trunc,_=env.step(a); done=term or trunc
        replay.add(s,a,r,ns,done); s=ns; total+=r; steps+=1
        if len(replay)>=batch:
            ss,aa,rr,nss,dd=replay.sample(batch)
            pred=q(ss).gather(1,aa.unsqueeze(1)).squeeze(1)
            with torch.no_grad(): y=rr+gamma*(1-dd)*target(nss).max(1).values
            loss=nn.functional.smooth_l1_loss(pred,y); opt.zero_grad(); loss.backward(); nn.utils.clip_grad_norm_(q.parameters(),1.0); opt.step(); losses.append(float(loss))
        if ep % target_every == 0 and t == 0: target.load_state_dict(q.state_dict())
        if done: break
    rewards.append(total); eps=max(eps_min,eps*eps_decay)
# deterministic evaluation
scores=[]; traj=[]
for e in range(30):
    s,_=env.reset(seed=1000+e); total=0
    for t in range(500):
        with torch.no_grad(): a=int(q(torch.tensor(s,dtype=torch.float32)).argmax())
        ns,r,term,trunc,_=env.step(a)
        if e==0 and t<120: traj.append([t,*s,a])
        s=ns; total+=r
        if term or trunc: break
    scores.append(total)
env.close()
metrics={'seed':SEED,'episodes':len(rewards),'mean_last_20':float(np.mean(rewards[-20:])),'mean_eval_30':float(np.mean(scores)),'std_eval_30':float(np.std(scores)),'best_eval':float(np.max(scores)),'final_epsilon':float(eps),'updates':len(losses)}
with open(os.path.join(OUT,'metrics.json'),'w') as f: json.dump(metrics,f,indent=2)
with open(os.path.join(OUT,'episode_rewards.json'),'w') as f: json.dump(rewards,f)
with open(os.path.join(OUT,'evaluation_scores.json'),'w') as f: json.dump(scores,f)

plt.rcParams.update({'font.family':'DejaVu Serif','font.size':11})
fig,ax=plt.subplots(figsize=(10,5.4)); ax.plot(rewards,color='#4063a8',alpha=.25,label='Episode reward'); ma=moving(rewards,20); ax.plot(np.arange(len(ma))+19,ma,color='#c0392b',lw=2.2,label='20-episode moving average'); ax.axhline(475,color='gray',ls='--',lw=1,label='Reference threshold (475)'); ax.set(xlabel='Episode',ylabel='Cumulative reward',title='DQN learning curve on CartPole-v1'); ax.legend(frameon=False); ax.grid(alpha=.2); fig.tight_layout(); fig.savefig(os.path.join(OUT,'learning_curve.png'),dpi=220); plt.close(fig)
fig,ax=plt.subplots(figsize=(10,5.2)); ax.plot(losses,color='#6a3d9a',alpha=.35); lm=moving(losses,200); ax.plot(np.arange(len(lm))+199,lm,color='#1b7837',lw=2,label='200-update moving average'); ax.set(xlabel='Gradient update',ylabel='Huber loss',title='Temporal-difference loss during training'); ax.legend(frameon=False); ax.grid(alpha=.2); fig.tight_layout(); fig.savefig(os.path.join(OUT,'loss_curve.png'),dpi=220); plt.close(fig)
fig,ax=plt.subplots(figsize=(7.4,4.8)); ax.bar(['Mean','Std. dev.','Best'],[np.mean(scores),np.std(scores),np.max(scores)],color=['#4063a8','#8da0cb','#c0392b']); ax.set_ylabel('Reward over 30 evaluation episodes'); ax.set_title('Greedy-policy evaluation summary'); ax.grid(axis='y',alpha=.2); fig.tight_layout(); fig.savefig(os.path.join(OUT,'evaluation_summary.png'),dpi=220); plt.close(fig)
fig,ax=plt.subplots(figsize=(10,5.2)); tr=np.asarray(traj); ax.plot(tr[:,0],tr[:,3],label='Pole angle (rad)',color='#c0392b',lw=2); ax2=ax.twinx(); ax2.step(tr[:,0],tr[:,4],where='post',label='Action (0=left, 1=right)',color='#4063a8',alpha=.7); ax.set_xlabel('Time step'); ax.set_ylabel('Pole angle (rad)',color='#c0392b'); ax2.set_ylabel('Action',color='#4063a8'); ax.set_title('Example greedy-policy trajectory'); ax.grid(alpha=.2); fig.tight_layout(); fig.savefig(os.path.join(OUT,'trajectory.png'),dpi=220); plt.close(fig)
# architecture diagram
fig,ax=plt.subplots(figsize=(12,3.5)); ax.axis('off'); boxes=[(0.03,'STATE\n4 values\nposition, velocity\nangle, angular velocity','#dbe9f6'),(0.25,'DENSE LAYER\n128 units\nReLU','#e8f3df'),(0.47,'DENSE LAYER\n128 units\nReLU','#e8f3df'),(0.69,'Q-VALUE HEAD\n2 outputs\nQ(left), Q(right)','#fbe3d5'),(0.88,'ACTION\nargmax Q\n0 or 1','#f1d9e8')]
for x,text,c in boxes:
    ax.text(x,0.5,text,ha='center',va='center',fontsize=12,bbox=dict(boxstyle='round,pad=.7',fc=c,ec='#555',lw=1.2))
for i in range(len(boxes)-1): ax.annotate('',xy=(boxes[i+1][0]-.06,.5),xytext=(boxes[i][0]+.075,.5),arrowprops=dict(arrowstyle='->',lw=2,color='#555'))
ax.text(.5,.08,'Online network trained by replayed transitions; target network supplies a delayed bootstrap target.',ha='center',fontsize=11,style='italic'); fig.tight_layout(); fig.savefig(os.path.join(OUT,'architecture.png'),dpi=220,bbox_inches='tight'); plt.close(fig)
print(json.dumps(metrics,indent=2))
