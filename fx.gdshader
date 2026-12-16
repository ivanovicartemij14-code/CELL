shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 flags;
uniform vec3 tint;
uniform float grade;
void fragment() {
    vec2 uv=SCREEN_UV;
    vec2 p=uv-vec2(0.5);
    float edge=smoothstep(0.08,0.5,dot(p,p));
    float mask=smoothstep(0.20,0.33,uv.y)*(1.0-smoothstep(0.84,0.9,uv.y));
    uv.x+=sin(uv.y*98.0+TIME*4.0)*flags.y*mask*0.0014*smoothstep(0.48,0.83,uv.y);
    vec3 col=texture(screen,uv).rgb;
    if(flags.z>0.0){
        vec2 shift=p*edge*0.004*mask;
        col.r=texture(screen,uv+shift).r;
        col.b=texture(screen,uv-shift).b;
    }
    if(flags.x>0.0){
        vec3 light=vec3(0.0);
        for(int i=0;i<8;i++){
            float a=float(i)*0.785398;
            vec2 off=vec2(cos(a),sin(a))*SCREEN_PIXEL_SIZE*(2.0+mod(float(i),2.0)*2.5);
            light+=max(texture(screen,uv+off).rgb-vec3(0.55),vec3(0.0));
        }
        col+=light*0.14*mask;
    }
    col*=mix(vec3(1.0),vec3(0.92)+tint*0.15,mask*grade);
    col*=1.0-edge*0.39*flags.w;
    COLOR=vec4(col,1.0);
}