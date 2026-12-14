
<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>API LIST</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet" integrity="sha384-QWTKZyjpPEjISv5WaRU9OFeRpok6YctnYmDr5pNlyT2bRjXh0JMhjY6hW+ALEwIH" crossorigin="anonymous">
  </head>
  <body>
     <table class="table table-striped">
         <thead>
             <tr>
                 <th>URI</th>
                 <th>Name</th>
                 <th>Prefix</th>
                 <th>Method</th>
             </tr>
         </thead>
         <tbody>
             @foreach ($routes as $routeKey => $routeValue)
                <tr>
                    <td>{{$routeValue->uri}}</td>
                    <td>{{$routeValue->getName()}}</td>
                    <td>{{$routeValue->getPrefix()}}</td>
                    <td>{{implode(', ', $routeValue->methods)}}</td>
                </tr>
            @endforeach
         </tbody>
    </table>
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js" integrity="sha384-YvpcrYf0tY3lHB60NNkmXc5s9fDVZLESaAA55NDzOxhy9GkcIdslK1eN7N6jIeHz" crossorigin="anonymous"></script>
  </body>
</html>
