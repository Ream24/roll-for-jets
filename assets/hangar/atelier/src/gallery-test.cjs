// Offline navigation smoke test. Run with Node from any directory.
const fs = require('node:fs'), path = require('node:path'), assert = require('node:assert/strict')
const root = path.join(__dirname, '..')
const html = fs.readFileSync(path.join(root,'Review.html'),'utf8')
const source = html.split('<script>')[1].split('</script>')[0]
const elements = {}
class Element {
  children=[]
  classList={toggle(){}}
  replaceChildren(){this.children=[]}
  append(o){this.children.push(o)}
  set src(file){assert(fs.existsSync(path.resolve(root,file)),file)}
}
const doc={getElementById(id){return elements[id]??=new Element()},createElement(){return new Element()}}
const test=`
let count=0,total=0
for(const sectionName of Object.keys(groups)){
  select(sectionName)
  for(const [key,name] of items){
    if(sectionName!=='Walkthrough')count++
    assert.equal($('title').textContent,name)
    split=false
    $('compare').onclick()
    assert.equal($('panel').children.length,$('compare').disabled?1:2)
    $('next').onclick()
    total++
  }
  $('prev').onclick()
  assert.equal(i,items.length-1)
}
assert.equal(count,22)
assert.equal(total,35)
console.log(count,'kits,',total,'views, all referenced images and navigation passed')
`
new Function('window','document','Image','assert',source+test)({addEventListener(){}},doc,Element,assert)
