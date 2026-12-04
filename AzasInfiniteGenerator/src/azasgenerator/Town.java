package azasgenerator;
import java.util.*;
import org.json.*;

/** Orthogonal footprints become connected, furnished native one-storey buildings. */
public final class Town {
    private static final JSONObject DATA=new JSONObject(Catalog.resource("design.json"));
    public static String structure(String group,int index){return DATA.getJSONObject("structures").getJSONArray(group).getString(index);}
    private record Piece(int family,String orient,int[][] offsets,String[] sprites){}
    private static final List<Piece> PIECES=pieces();
    private static final Map<String,Lots.Plot> CACHE=new LinkedHashMap<>(32,.75f,true){private static final long serialVersionUID=1;protected boolean removeEldestEntry(Map.Entry<String,Lots.Plot> e){return size()>32;}};
    private static List<Piece> pieces(){List<Piece> out=new ArrayList<>();JSONArray groups=DATA.getJSONArray("groups"),families=DATA.getJSONArray("families");
        for(int i=0;i<groups.length();i++){JSONObject g=groups.getJSONObject(i);int family=0;while(!families.getString(family).equals(g.getString("family")))family++;
            JSONArray tiles=g.getJSONArray("tiles");int[][] offsets=new int[tiles.length()][2];String[] sprites=new String[tiles.length()];
            for(int j=0;j<tiles.length();j++){JSONArray a=tiles.getJSONArray(j);offsets[j]=new int[]{a.getInt(0),a.getInt(1)};sprites[j]=a.getString(2);}out.add(new Piece(family,g.getString("orient"),offsets,sprites));
        }return List.copyOf(out);
    }
    private record Edge(int x,int y,int face,int a,int b){}
    private static int at(int[] rooms,int w,int h,int x,int y){return x<0||y<0||x>=w||y>=h?0:rooms[y*w+x];}
    private static void add(Map<Long,List<Catalog.Tile>> out,int x,int y,int z,String sprite,String kind){out.computeIfAbsent(Catalog.key(x,y),k->new ArrayList<>()).add(new Catalog.Tile(z,sprite,kind));}
    public static synchronized Lots.Plot build(Design.Mark m,Landscape t){
        String key=t.seed+":"+m.type()+":"+m.radius()+":"+m.strength()+":"+m.variation()+":"+m.pool()+":"+Arrays.toString(m.xy());
        Lots.Plot old=CACHE.get(key);if(old!=null)return old;Lots.Plot p=make(m,t);CACHE.put(key,p);return p;
    }
    private static Lots.Plot make(Design.Mark m,Landscape t){
        int w=m.x1()-m.x0(),h=m.y1()-m.y0(),size=m.radius();int[] rooms=new int[w*h];boolean[] inside=new boolean[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++)inside[y*w+x]=m.inside(m.x0()+x+.5f,m.y0()+y+.5f);
        int count=0;int[][] directions={{1,0},{-1,0},{0,1},{0,-1}};
        // Each connected piece of a room grid gets its own RoomDef, including L shapes.
        for(int start=0;start<rooms.length;start++)if(inside[start]&&rooms[start]==0){int id=++count;ArrayDeque<Integer> q=new ArrayDeque<>();q.add(start);rooms[start]=id;int gx=(start%w)/size,gy=(start/w)/size;
            while(!q.isEmpty()){int a=q.removeFirst();for(int[] d:directions){int x=a%w+d[0],y=a/w+d[1];if(x<0||y<0||x>=w||y>=h||x/size!=gx||y/size!=gy)continue;int n=y*w+x;if(inside[n]&&rooms[n]==0){rooms[n]=id;q.add(n);}}}
        }
        // Small sliver rooms are merged through an actual shared edge.
        for(int id=1;id<=count;id++){int tiles=0,neighbor=0;for(int n=0;n<rooms.length;n++)if(rooms[n]==id){tiles++;for(int[] d:directions){int other=at(rooms,w,h,n%w+d[0],n/w+d[1]);if(other>0&&other!=id)neighbor=other;}}if(tiles<6&&neighbor>0)for(int n=0;n<rooms.length;n++)if(rooms[n]==id)rooms[n]=neighbor;}
        Map<Integer,Integer> ids=new LinkedHashMap<>();for(int n:rooms)if(n>0)ids.computeIfAbsent(n,k->ids.size()+1);for(int n=0;n<rooms.length;n++)if(rooms[n]>0)rooms[n]=ids.get(rooms[n]);count=ids.size();
        List<String> names=new ArrayList<>();String[][] types={{"livingroom","kitchen","bedroom","bathroom"},{"generalstore","office","storage","bathroom"},{"warehouse","storage","office","bathroom"},{"classroom","library","office","bathroom"}};
        for(int id=0;id<count;id++)names.add(types[m.type()][id%4]);
        List<Edge> edges=new ArrayList<>();for(int y=0;y<=h;y++)for(int x=0;x<=w;x++)for(int face=0;face<2;face++){
            int a=at(rooms,w,h,x,y),b=at(rooms,w,h,x-(face==1?1:0),y-(face==0?1:0));if(a!=b&&(a>0||b>0))edges.add(new Edge(x,y,face,a,b));
        }
        // Deterministic spanning tree of room adjacencies: every room reaches outdoors.
        Edge entry=edges.stream().filter(e->e.face==0&&e.a>0&&e.b==0).min(Comparator.comparingInt(e->e.y*100+Math.abs(e.x-w/2))).orElseThrow();
        Set<Edge> doors=new HashSet<>();doors.add(entry);Set<Integer> connected=new HashSet<>();connected.add(entry.a);
        List<Edge> shuffled=new ArrayList<>(edges);shuffled.sort(Comparator.comparingDouble(e->t.lattice(m.x0()+e.x,m.y0()+e.y,4811+e.face)));
        while(connected.size()<count){Edge next=shuffled.stream().filter(e->e.a>0&&e.b>0&&connected.contains(e.a)!=connected.contains(e.b)).findFirst().orElseThrow(()->new IllegalArgumentException("Lot has disconnected islands"));doors.add(next);connected.add(next.a);connected.add(next.b);}
        boolean[] reserved=new boolean[w*h],occupied=new boolean[w*h];
        for(int id=1;id<=count;id++){
            List<Integer> endpoints=new ArrayList<>();for(Edge e:doors){if(e.a==id)endpoints.add(e.y*w+e.x);if(e.b==id)endpoints.add((e.y-(e.face==0?1:0))*w+e.x-(e.face==1?1:0));}
            if(endpoints.isEmpty())continue;int root=endpoints.get(0);int[] parent=new int[w*h];Arrays.fill(parent,-1);ArrayDeque<Integer> q=new ArrayDeque<>();q.add(root);parent[root]=root;
            while(!q.isEmpty()){int a=q.removeFirst();for(int[] d:directions){int x=a%w+d[0],y=a/w+d[1];if(at(rooms,w,h,x,y)!=id)continue;int n=y*w+x;if(parent[n]<0){parent[n]=a;q.add(n);}}}
            int center=root;float score=Float.MAX_VALUE;for(int n=0;n<rooms.length;n++)if(rooms[n]==id){float v=(float)Math.hypot(n%w-root%w,n/w-root/w);if(v>1&&Math.abs(v-size/2f)<score){score=Math.abs(v-size/2f);center=n;}}endpoints.add(center);
            for(int target:endpoints){int n=target;while(n!=root){reserved[n]=true;n=parent[n];if(n<0)throw new IllegalArgumentException("Invalid room path");}reserved[root]=true;}
            // Keep the landing directly inside every door clear.
            for(int target:endpoints)for(int[] d:directions){int x=target%w+d[0],y=target/w+d[1];if(at(rooms,w,h,x,y)==id)reserved[y*w+x]=true;}
        }
        Map<Long,List<Catalog.Tile>> cols=new HashMap<>();String floor=structure("floors",m.type());
        for(int y=0;y<h;y++)for(int x=0;x<w;x++)if(at(rooms,w,h,x,y)>0){add(cols,x,y,0,floor,"floor");}
        Roofs.build(cols,rooms,w,h,m.type(),Math.min(4,m.variation()));
        for(Edge e:edges){boolean door=doors.contains(e),window=!door&&(e.a==0||e.b==0)&&(e.x+e.y)%5==2;
            add(cols,e.x,e.y,0,structure(door?"frame":window?"windowWall":"wall",e.face),door?"frame":"wall");
            if(door||window)add(cols,e.x,e.y,0,structure(door?"door":"window",e.face),door?"door":"window");
        }
        for(int id=1;id<=count;id++){
            String name=names.get(id-1);int allowed=switch(name){case "bedroom"->1|2|4|32;case "kitchen"->4|8|32;case "bathroom"->16;case "office"->2|4|32|64;case "warehouse","storage"->32|128;case "generalstore","library"->2|4|32;case "classroom"->2|4|32|64;default->2|4|32;};allowed&=m.pool();
            List<Piece> choices=new ArrayList<>();for(Piece p:PIECES)if((allowed&(1<<p.family))!=0)choices.add(p);if(choices.isEmpty())continue;
            int priority=switch(name){case "bedroom"->0;case "kitchen"->3;case "bathroom"->4;case "office"->6;case "warehouse","storage","generalstore","library"->5;case "classroom"->2;default->1;};
            List<Piece> preferred=choices.stream().filter(a->a.family==priority).toList();
            int successes=0,area=0;for(int room:rooms)if(room==id)area++;int target=Math.max(1,area/10)*m.strength()/100;
            for(int attempt=0;attempt<area*6&&successes<target;attempt++){
                int x=(int)(t.lattice(m.x0()+id,m.y0()+attempt,4841)*w),y=(int)(t.lattice(m.x0()+attempt,m.y0()+id,4842)*h);if(at(rooms,w,h,x,y)!=id)continue;
                List<Piece> pool=successes==0&&attempt<area*3&&!preferred.isEmpty()?preferred:choices;
                Piece p=pool.get(Math.min(pool.size()-1,(int)(t.lattice(m.x0()+attempt,m.y0()+id,4843)*pool.size())));boolean fits=true;
                for(int[] d:p.offsets){int xx=x+d[0],yy=y+d[1];if(at(rooms,w,h,xx,yy)!=id||reserved[yy*w+xx]||occupied[yy*w+xx]){fits=false;break;}}
                if(!fits)continue;
                int maxX=0,maxY=0;for(int[] d:p.offsets){maxX=Math.max(maxX,d[0]);maxY=Math.max(maxY,d[1]);}
                // Bed/counter/storage backs meet a wall; complete groups retain
                // BuildingEd's supplied orientation and tile offsets.
                boolean wall=switch(p.orient){case "N"->at(rooms,w,h,x,y+maxY+1)!=id;case "S"->at(rooms,w,h,x,y-1)!=id;case "E"->at(rooms,w,h,x-1,y)!=id;default->at(rooms,w,h,x+maxX+1,y)!=id;};
                if(p.family!=2&&p.family!=1&&!wall)continue;
                if(p.family==1&&!wall){boolean nearTable=false;for(int dy=-2;dy<=2;dy++)for(int dx=-2;dx<=2;dx++)if(at(rooms,w,h,x+dx,y+dy)==id&&occupied[(y+dy)*w+x+dx])nearTable=true;if(!nearTable)continue;}
                for(int k=0;k<p.sprites.length;k++){int xx=x+p.offsets[k][0],yy=y+p.offsets[k][1];occupied[yy*w+xx]=true;add(cols,xx,yy,0,p.sprites[k],"furniture");}successes++;
            }
        }
        Map<Long,List<Catalog.Tile>> frozen=new HashMap<>();cols.forEach((k,v)->frozen.put(k,List.copyOf(v)));
        Catalog.Building b=new Catalog.Building("Drawn "+m.type()+" at "+m.x0()+","+m.y0(),new String[]{"residential","commercial","industrial","misc"}[m.type()],"n",w,h,Map.copyOf(frozen),new int[][]{rooms},List.copyOf(names));
        return new Lots.Plot(m.x0(),m.y0(),b,0);
    }
}
