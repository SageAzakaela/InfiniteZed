package azasgenerator;

import java.util.*;

/** Exact counterpart of AIGTown/Planner's cell partitions and integer RNG. */
final class BlockLayout {
    record Block(int x,int y,int w,int h) {}
    private final int[][][] cells=new int[2][251][];
    private final List<int[]> patterns=new ArrayList<>();
    private final int road,walk,lotsMin,lotsMax,houseW,houseH,min,max;
    BlockLayout(String seed,Rules r){
        road=r.integer("Town_RoadWidth",6,4,12);walk=r.integer("Town_SidewalkWidth",2,1,4);
        lotsMin=r.integer("Town_LotsMin",4,1,12);lotsMax=r.integer("Town_LotsMax",8,1,12);
        houseW=r.integer("Town_WidthMin",12,10,64);houseH=r.integer("Town_DepthMin",18,12,64);
        min=((r.integer("Town_BlockMin",80,56,256)+7)/8)*8;max=r.integer("Town_BlockMax",128,56,256)/8*8;
        visit(0,new ArrayList<>(),min);
        if(patterns.isEmpty())throw new IllegalArgumentException("These blocks cannot fit the requested houses and lots. Increase block size or reduce house size/lot count.");
        // Installed Kahlua string.byte reads Java UTF-16 code units, unlike a
        // UTF-8 byte loop. Match that runtime for non-ASCII world seeds too.
        long folded=1;for(char c:seed.toCharArray())folded=(folded*31+c)%2147483646L;folded=Math.max(1,folded);
        for(int axis=0;axis<2;axis++)for(int cell=0;cell<251;cell++){
            long hashed=((folded+cell*7381L+(axis+1)*19391L+17*104729L)%2147483647L*48271)%2147483647L;
            var random=new Rng(hashed);int[] a=patterns.get(random.next(patterns.size())).clone();
            for(int i=a.length-1;i>0;i--){int j=random.next(i+1),v=a[i];a[i]=a[j];a[j]=v;}
            cells[axis][cell]=a;
        }
    }
    private boolean fits(int w,int h){
        for(int nx=1;nx<=12;nx++)for(int ny=1;ny<=12;ny++)if(nx*ny>=lotsMin&&nx*ny<=lotsMax){
            int pw=(w-road-2*walk)/nx,ph=(h-road-2*walk)/ny;
            if(pw>=houseW+10&&ph>=houseH+10||ph>=houseW+10&&pw>=houseH+10)return true;
        }return false;
    }
    private void visit(int total,List<Integer> sequence,int start){
        if(total==256){for(int w:sequence)for(int h:sequence)if(!fits(w,h))return;patterns.add(sequence.stream().mapToInt(Integer::intValue).toArray());return;}
        for(int n=start;n<=max;n+=8)if(total+n<=256){sequence.add(n);visit(total+n,sequence,n);sequence.remove(sequence.size()-1);}
    }
    private static final class Rng {long state;Rng(long seed){state=seed%2147483646L+1;}int next(int size){state=state*48271%2147483647L;return (int)(state%size);}}
    int[] axis(int axis,int cell){return cells[axis][cell];}
    Block at(int x,int y){int xx=x/256*256,yy=y/256*256,w=0,h=0;
        for(int n:cells[0][x/256]){w=n;if(x<xx+n)break;xx+=n;}
        for(int n:cells[1][y/256]){h=n;if(y<yy+n)break;yy+=n;}
        return new Block(xx,yy,w,h);
    }
}
